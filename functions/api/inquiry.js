/**
 * Cloudflare Pages Function: POST /api/inquiry
 * Sends B2B RFQ inquiries directly to sales@fujihengpower.com via Resend API
 * (or optional Webhook such as Feishu / WeCom / DingTalk / Zapier).
 *
 * Configure environment variables in Cloudflare Pages -> Settings -> Environment Variables:
 *   RESEND_API_KEY   = re_xxxxxxxxxxxx
 *   INQUIRY_TO_EMAIL = sales@fujihengpower.com
 *   INQUIRY_FROM     = RFQ Desk <rfq@fujihengpower.com>
 *   WEBHOOK_URL      = (optional) https://...
 */
export async function onRequestPost(context) {
  const { request, env } = context;
  const corsHeaders = {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*'
  };

  try {
    const body = await request.json();

    // Honeypot anti-spam check
    if (body.website) {
      return new Response(JSON.stringify({ ok: true }), { status: 200, headers: corsHeaders });
    }

    const name = String(body.name || '').trim();
    const company = String(body.company || '').trim();
    const email = String(body.email || '').trim();
    const market = String(body.market || 'Unspecified').trim();
    const message = String(body.message || '').trim();
    const items = Array.isArray(body.items) ? body.items : [];
    const pageUrl = String(body.pageUrl || '').trim();
    const lang = String(body.lang || 'en').trim();

    if (!name || !email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return new Response(
        JSON.stringify({ ok: false, error: 'Valid name and business email are required.' }),
        { status: 400, headers: corsHeaders }
      );
    }

    const itemLines = items.length
      ? items.map((x, i) => `${i + 1}. ${x.id} — ${x.name} (${x.spec || ''})`).join('\n')
      : 'General inquiry (no specific SKU added to quote cart)';

    const subject = `[FUJIHENG RFQ · ${lang.toUpperCase()}] ${company || name} — ${items.length ? items.map(i => i.id).slice(0, 3).join(', ') : 'New Inquiry'}`;
    const textBody = [
      `New B2B Quotation Request from fujihengpower.com`,
      `================================================`,
      `Name: ${name}`,
      `Company: ${company || '-'}`,
      `Email: ${email}`,
      `Target Market: ${market}`,
      `Language: ${lang.toUpperCase()}`,
      `Source Page: ${pageUrl || '-'}`,
      ``,
      `Selected Models:`,
      itemLines,
      ``,
      `Message / Requirements:`,
      message || '(none)'
    ].join('\n');

    // 1. Send email via Resend if configured
    if (env.RESEND_API_KEY) {
      const toEmail = env.INQUIRY_TO_EMAIL || 'sales@fujihengpower.com';
      const fromEmail = env.INQUIRY_FROM || 'FUJIHENG RFQ <rfq@fujihengpower.com>';
      const res = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${env.RESEND_API_KEY}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({
          from: fromEmail,
          to: [toEmail],
          reply_to: email,
          subject,
          text: textBody
        })
      });
      if (!res.ok) {
        const errText = await res.text();
        return new Response(
          JSON.stringify({ ok: false, error: 'Email delivery error', detail: errText }),
          { status: 502, headers: corsHeaders }
        );
      }
    }

    // 2. Optional webhook notification (WeCom / Feishu / Slack / CRM)
    if (env.WEBHOOK_URL) {
      await fetch(env.WEBHOOK_URL, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ msgtype: 'text', text: { content: `${subject}\n\n${textBody}` } })
      }).catch(() => {});
    }

    return new Response(JSON.stringify({ ok: true }), { status: 200, headers: corsHeaders });
  } catch (err) {
    return new Response(
      JSON.stringify({ ok: false, error: 'Invalid request payload.' }),
      { status: 400, headers: corsHeaders }
    );
  }
}
