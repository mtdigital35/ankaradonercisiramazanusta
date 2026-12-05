import { createClient } from 'npm:@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Content-Type': 'application/json; charset=utf-8',
}
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: corsHeaders })
const fail = (message: string, status = 400) => json({ error: message }, status)

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })
  if (req.method !== 'POST') return fail('method_not_allowed', 405)
  try {
    const authHeader = req.headers.get('Authorization') ?? ''
    const jwt = authHeader.replace(/^Bearer\s+/i, '')
    if (!jwt) return fail('authentication_required', 401)

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const secretMap = JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') ?? '{}')
    const secretKey = secretMap.default ?? Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')
    if (!supabaseUrl || !secretKey) return fail('server_configuration_missing', 500)
    const admin = createClient(supabaseUrl, secretKey, { auth: { persistSession: false, autoRefreshToken: false } })
    const { data: authData, error: authError } = await admin.auth.getUser(jwt)
    if (authError || !authData.user) return fail('invalid_session', 401)

    const body = await req.json()
    const { items, customer_name, customer_phone, delivery_address, note = '', payment_method = 'cash_on_delivery' } = body ?? {}
    if (!Array.isArray(items) || items.length < 1 || items.length > 30) return fail('invalid_items')
    if (typeof customer_name !== 'string' || customer_name.trim().length < 2 || customer_name.length > 100) return fail('invalid_customer_name')
    if (typeof customer_phone !== 'string' || customer_phone.trim().length < 7 || customer_phone.length > 30) return fail('invalid_phone')
    if (typeof delivery_address !== 'string' || delivery_address.trim().length < 8 || delivery_address.length > 500) return fail('invalid_address')
    if (typeof note !== 'string' || note.length > 300) return fail('invalid_note')
    if (!['cash_on_delivery', 'card_on_delivery'].includes(payment_method)) return fail('payment_method_not_enabled')

    const quantities = new Map<string, number>()
    for (const item of items) {
      if (typeof item?.variant_id !== 'string' || !/^[0-9a-f-]{36}$/i.test(item.variant_id)) return fail('invalid_variant')
      if (!Number.isInteger(item.quantity) || item.quantity < 1 || item.quantity > 20) return fail('invalid_quantity')
      quantities.set(item.variant_id, (quantities.get(item.variant_id) ?? 0) + item.quantity)
    }
    if ([...quantities.values()].some(q => q > 20)) return fail('quantity_limit_exceeded')
    const variantIds = [...quantities.keys()]
    const { data: variants, error: variantsError } = await admin.from('product_variants')
      .select('id,label,grams,price_kurus,is_available,product_id').in('id', variantIds)
    if (variantsError) throw variantsError
    if (!variants || variants.length !== variantIds.length) return fail('menu_item_not_found')
    if (variants.some(v => !v.is_available || !Number.isInteger(v.price_kurus) || v.price_kurus <= 0)) return fail('menu_price_unavailable')
    const productIds = [...new Set(variants.map(v => v.product_id))]
    const { data: products, error: productsError } = await admin.from('products')
      .select('id,name,is_active').in('id', productIds)
    if (productsError) throw productsError
    const productById = new Map((products ?? []).map(p => [p.id, p]))
    if (variants.some(v => !productById.get(v.product_id)?.is_active)) return fail('menu_item_unavailable')

    const total = variants.reduce((sum, v) => sum + v.price_kurus * quantities.get(v.id)!, 0)
    if (!Number.isSafeInteger(total) || total <= 0) return fail('invalid_total')
    const { data: order, error: orderError } = await admin.from('orders').insert({
      user_id: authData.user.id,
      customer_name: customer_name.trim(),
      customer_phone: customer_phone.trim(),
      delivery_address: delivery_address.trim(),
      note: note.trim(),
      status: 'received',
      payment_method,
      payment_status: 'pending',
      total_kurus: total,
    }).select('id').single()
    if (orderError) throw orderError
    const itemRows = variants.map(v => ({
      order_id: order.id,
      product_id: v.product_id,
      variant_id: v.id,
      name_snapshot: productById.get(v.product_id)!.name,
      variant_label: v.label,
      quantity: quantities.get(v.id)!,
      unit_price_kurus: v.price_kurus,
    }))
    const { error: itemError } = await admin.from('order_items').insert(itemRows)
    if (itemError) {
      await admin.from('orders').delete().eq('id', order.id)
      throw itemError
    }
    return json({ order_id: order.id, status: 'received', total_kurus: total })
  } catch (error) {
    console.error('create-order failed', error)
    return fail('order_could_not_be_created', 500)
  }
})
