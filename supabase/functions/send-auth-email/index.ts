import { Webhook } from 'npm:standardwebhooks@1.0.0'

type EmailActionData = {
  token?: string
  token_hash?: string
  redirect_to?: string
  email_action_type?: string
  site_url?: string
  token_new?: string
  token_hash_new?: string
}

type HookPayload = {
  user?: {
    email?: string
    new_email?: string
  }
  email_data?: EmailActionData
}

type EmailCopy = {
  title: string
  message: string
  button: string
}

const PUBLIC_SITE_URL = 'https://mtdigital35.github.io/ankaradonercisiramazanusta/'
const API_URL = 'https://api.brevo.com/v3/smtp/email'
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
  })

const emailCopies: Record<string, EmailCopy> = {
  signup: {
    title: 'E-posta adresinizi doğrulayın',
    message: 'Ankara Dönercisi Ramazan Usta hesabınızı etkinleştirmek için e-posta adresinizi doğrulayın.',
    button: 'E-postamı doğrula',
  },
  invite: {
    title: 'Hesap davetiniz hazır',
    message: 'Hesabınıza katılma davetini kabul etmek için aşağıdaki güvenli bağlantıyı kullanın.',
    button: 'Daveti kabul et',
  },
  magiclink: {
    title: 'Güvenli giriş bağlantınız',
    message: 'Hesabınıza giriş yapmak için aşağıdaki bağlantıyı kullanın.',
    button: 'Giriş yap',
  },
  recovery: {
    title: 'Şifrenizi yenileyin',
    message: 'Şifrenizi yenileme isteği aldık. Yeni şifrenizi belirlemek için aşağıdaki bağlantıyı kullanın.',
    button: 'Şifremi yenile',
  },
  email_change: {
    title: 'E-posta adresi değişikliğini doğrulayın',
    message: 'Hesabınızdaki e-posta adresi değişikliğini tamamlamak için aşağıdaki bağlantıyı kullanın.',
    button: 'E-posta değişikliğini doğrula',
  },
  reauthentication: {
    title: 'Hesap işlemini doğrulayın',
    message: 'Hassas hesap işlemini tamamlamak için aşağıdaki doğrulama bağlantısını kullanın.',
    button: 'İşlemi doğrula',
  },
  password_changed_notification: {
    title: 'Şifreniz güncellendi',
    message: 'Ankara Dönercisi Ramazan Usta hesabınızın şifresi değiştirildi. Bu işlemi siz yapmadıysanız hesabınızı kontrol edin.',
    button: 'Hesabı aç',
  },
  email_changed_notification: {
    title: 'E-posta adresiniz güncellendi',
    message: 'Ankara Dönercisi Ramazan Usta hesabınızın e-posta adresi değiştirildi. Bu işlemi siz yapmadıysanız hesabınızı kontrol edin.',
    button: 'Hesabı aç',
  },
  phone_changed_notification: {
    title: 'Telefon numaranız güncellendi',
    message: 'Ankara Dönercisi Ramazan Usta hesabınızın telefon numarası değiştirildi. Bu işlemi siz yapmadıysanız hesabınızı kontrol edin.',
    button: 'Hesabı aç',
  },
  identity_linked_notification: {
    title: 'Yeni bir giriş yöntemi eklendi',
    message: 'Hesabınıza yeni bir giriş yöntemi bağlandı. Bu işlemi siz yapmadıysanız hesabınızı kontrol edin.',
    button: 'Hesabı aç',
  },
  identity_unlinked_notification: {
    title: 'Bir giriş yöntemi kaldırıldı',
    message: 'Hesabınızdan bir giriş yöntemi kaldırıldı. Bu işlemi siz yapmadıysanız hesabınızı kontrol edin.',
    button: 'Hesabı aç',
  },
  mfa_factor_enrolled_notification: {
    title: 'Yeni bir doğrulama yöntemi eklendi',
    message: 'Hesabınıza yeni bir doğrulama yöntemi eklendi. Bu işlemi siz yapmadıysanız hesabınızı kontrol edin.',
    button: 'Hesabı aç',
  },
  mfa_factor_unenrolled_notification: {
    title: 'Bir doğrulama yöntemi kaldırıldı',
    message: 'Hesabınızdan bir doğrulama yöntemi kaldırıldı. Bu işlemi siz yapmadıysanız hesabınızı kontrol edin.',
    button: 'Hesabı aç',
  },
  default: {
    title: 'Hesabınızla ilgili bir işlem var',
    message: 'Hesabınızda bir işlem başlatıldı. Devam etmek için aşağıdaki güvenli bağlantıyı kullanın.',
    button: 'Hesabı aç',
  },
}

function safeRedirectTo(value?: string): string {
  if (!value) return PUBLIC_SITE_URL
  try {
    const candidate = new URL(value)
    const site = new URL(PUBLIC_SITE_URL)
    if (candidate.protocol === 'https:' && candidate.origin === site.origin && candidate.pathname.startsWith(site.pathname)) {
      return candidate.toString()
    }
  } catch {
    // Use the fixed public site URL for malformed or non-allowlisted redirects.
  }
  return PUBLIC_SITE_URL
}

function createVerifyUrl(tokenHash: string, actionType: string, redirectTo: string): string {
  const supabaseUrl = Deno.env.get('SUPABASE_URL')
  if (!supabaseUrl) throw new Error('supabase_url_missing')

  // Supabase's current email confirmation type for sign-up is `email`.
  const verifyType = actionType === 'signup' ? 'email' : actionType
  const url = new URL('/auth/v1/verify', supabaseUrl)
  url.searchParams.set('token', tokenHash)
  url.searchParams.set('type', verifyType)
  url.searchParams.set('redirect_to', safeRedirectTo(redirectTo))
  return url.toString()
}

async function sendTemplateEmail(
  apiKey: string,
  templateId: number,
  recipient: string,
  copy: EmailCopy,
  actionUrl: string,
  token = '',
): Promise<boolean> {
  const response = await fetch(API_URL, {
    method: 'POST',
    headers: {
      'api-key': apiKey,
      'Content-Type': 'application/json',
      Accept: 'application/json',
    },
    body: JSON.stringify({
      templateId,
      to: [{ email: recipient }],
      params: {
        action_title: copy.title,
        action_message: copy.message,
        button_label: copy.button,
        action_url: actionUrl,
        otp: token,
      },
    }),
  })

  if (!response.ok) {
    // Do not log the request body, recipient address, verification token, or API key.
    console.error('Brevo transactional email failed with status', response.status)
    return false
  }
  return true
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'method_not_allowed' }, 405)

  const apiKey = Deno.env.get('BREVO_API_KEY')
  const templateId = Number(Deno.env.get('BREVO_AUTH_TEMPLATE_ID'))
  const rawSecret = Deno.env.get('SEND_EMAIL_HOOK_SECRET') ?? ''
  const hookSecret = rawSecret.replace(/^v1,whsec_/, '')
  if (!apiKey || !Number.isSafeInteger(templateId) || templateId <= 0 || !hookSecret) {
    return json({ error: 'server_configuration_missing' }, 500)
  }

  let payload: HookPayload
  try {
    const rawBody = await req.text()
    const webhook = new Webhook(hookSecret)
    payload = webhook.verify(rawBody, Object.fromEntries(req.headers)) as HookPayload
  } catch {
    return json({ error: 'invalid_hook_signature_or_payload' }, 401)
  }

  const user = payload.user
  const data = payload.email_data
  const actionType = data?.email_action_type
  if (!user || !data || !actionType) return json({ error: 'invalid_auth_email_payload' }, 400)

  const fallbackUrl = safeRedirectTo(data.redirect_to)
  const copy = emailCopies[actionType] ?? emailCopies.default

  if (actionType === 'email_change') {
    const deliveries: Array<{ recipient: string; hash: string; token: string }> = []
    if (user.email && data.token_hash_new && data.token) {
      deliveries.push({ recipient: user.email, hash: data.token_hash_new, token: data.token })
    }
    if (user.new_email && data.token_hash) {
      deliveries.push({ recipient: user.new_email, hash: data.token_hash, token: data.token_new || data.token || '' })
    }
    if (deliveries.length === 0) return json({ error: 'email_change_payload_incomplete' }, 400)

    for (const delivery of deliveries) {
      const actionUrl = createVerifyUrl(delivery.hash, actionType, data.redirect_to || fallbackUrl)
      const sent = await sendTemplateEmail(apiKey, templateId, delivery.recipient, copy, actionUrl, delivery.token)
      if (!sent) return json({ error: 'email_provider_failed' }, 502)
    }
    return json({})
  }

  if (!user.email) return json({ error: 'recipient_missing' }, 400)
  const actionUrl = data.token_hash
    ? createVerifyUrl(data.token_hash, actionType, data.redirect_to || fallbackUrl)
    : fallbackUrl
  const sent = await sendTemplateEmail(apiKey, templateId, user.email, copy, actionUrl, data.token || '')
  if (!sent) return json({ error: 'email_provider_failed' }, 502)
  return json({})
})
