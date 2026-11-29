const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '../../.env') });
const nodemailer = require('nodemailer');

/**
 * Configure email transporter
 * Supports Gmail or any standard SMTP service.
 * If credentials are missing, logs the email gracefully so the app never crashes.
 */
const createTransporter = () => {
  const host = process.env.SMTP_HOST || 'smtp.gmail.com';
  const port = parseInt(process.env.SMTP_PORT || '465', 10);
  const user = process.env.EMAIL_USER || process.env.SMTP_USER;
  const pass = process.env.EMAIL_PASS || process.env.SMTP_PASS;

  if (!user || !pass) {
    return null;
  }

  const isGmail = host === 'smtp.gmail.com' || (user && user.includes('@gmail.com'));

  // Gmail direct SSL connection with IPv4 forced to avoid Windows DNS/IPv6 30-second delays
  if (isGmail) {
    return nodemailer.createTransport({
      host: 'smtp.gmail.com',
      port: 465,
      secure: true,
      auth: {
        user,
        pass,
      },
      family: 4,
      connectionTimeout: 10000,
      greetingTimeout: 10000,
      socketTimeout: 15000,
    });
  }

  return nodemailer.createTransport({
    host,
    port,
    secure: port === 465,
    auth: {
      user,
      pass,
    },
    family: 4,
    connectionTimeout: 10000,
    greetingTimeout: 10000,
    socketTimeout: 15000,
  });
};

/**
 * Send client activation invitation email with Activation Token, 6-digit OTP and activation link
 */
const sendClientInvitationEmail = async ({
  toEmail,
  clientName,
  caseCode,
  destinationCountry,
  visaCategory,
  inviteOtp,
  inviteToken,
  activationLink,
}) => {
  const senderEmail =
    process.env.EMAIL_USER || process.env.SMTP_USER || 'visaassistofficials@gmail.com';
  const transporter = createTransporter();

  const tokenDisplay = inviteToken || 'VA-PENDING';
  const subject = `Visa Assist — Account Activation (Token: ${tokenDisplay}) & Case: ${caseCode}`;

  const plainTextContent = `Assalam-o-Alaikum, ${clientName}!\n\n` +
    `Your official EU visa file has been opened by your consultant.\n\n` +
    `Case Code: ${caseCode}\n` +
    `Destination: ${destinationCountry}\n` +
    `Visa Category: ${visaCategory}\n\n` +
    `--------------------------------------------------\n` +
    `ACTIVATION CREDENTIALS:\n` +
    `Activation Token : ${tokenDisplay}\n` +
    `6-Digit OTP Code : ${inviteOtp}\n` +
    `--------------------------------------------------\n\n` +
    `Quick Activation Link:\n${activationLink}\n\n` +
    `Or open the Visa Assist App, select "Activate Client Account", and enter:\n` +
    `- Email or Token: ${toEmail} (or ${tokenDisplay})\n` +
    `- OTP Code: ${inviteOtp}\n` +
    `- Choose your secure password\n\n` +
    `Visa Assist — AI-Powered EU Visa Consultancy System`;

  const htmlContent = `
    <!DOCTYPE html>
    <html>
    <head>
      <meta charset="utf-8" />
      <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f7f3f3; margin: 0; padding: 20px; color: #2d181a; }
        .container { max-width: 560px; margin: 0 auto; background: #ffffff; border-radius: 16px; overflow: hidden; border: 1px solid #ebdada; box-shadow: 0 4px 18px rgba(128,0,32,0.08); }
        .header { background: #800020; padding: 24px 20px; text-align: center; color: #ffffff; }
        .header h1 { margin: 0; font-size: 22px; font-weight: 700; letter-spacing: 0.5px; }
        .header p { margin: 4px 0 0; font-size: 13px; opacity: 0.9; }
        .body { padding: 24px 24px 18px; }
        .greeting { font-size: 16px; font-weight: 600; margin-bottom: 12px; }
        .info-box { background: #faf5f5; border-left: 4px solid #800020; padding: 12px 16px; border-radius: 6px; margin: 16px 0; font-size: 13.5px; line-height: 1.6; }
        .credential-container { background: #fdf6f7; border: 1.5px dashed #800020; border-radius: 12px; padding: 18px; margin: 20px 0; text-align: center; }
        .badge-row { display: flex; justify-content: center; gap: 14px; margin: 12px 0; flex-wrap: wrap; }
        .badge { background: #ffffff; border: 1px solid #e0c2c8; border-radius: 8px; padding: 10px 18px; display: inline-block; min-width: 140px; }
        .badge-label { font-size: 11px; text-transform: uppercase; color: #800020; font-weight: 700; letter-spacing: 0.8px; margin-bottom: 4px; }
        .badge-value { font-size: 22px; font-weight: 800; color: #800020; letter-spacing: 2px; }
        .otp-val { font-size: 28px; letter-spacing: 5px; }
        .btn { display: inline-block; background: #800020; color: #ffffff !important; text-decoration: none; padding: 12px 28px; border-radius: 10px; font-weight: 700; font-size: 14px; margin-top: 10px; text-align: center; }
        .footer { padding: 16px 20px; font-size: 11.5px; color: #7a6e6f; text-align: center; background: #faf5f5; border-top: 1px solid #eee; }
      </style>
    </head>
    <body>
      <div class="container">
        <div class="header">
          <h1>VISA ASSIST</h1>
          <p>AI-Powered EU Visa Consultancy System</p>
        </div>
        <div class="body">
          <div class="greeting">Assalam-o-Alaikum, ${clientName}!</div>
          <p>Your official visa file has been opened by your consultant. You can now activate your account to upload documents, track the 7-stage workflow, and chat directly with your assigned consultants.</p>
          
          <div class="info-box">
            <strong>Case Code:</strong> ${caseCode}<br/>
            <strong>Destination:</strong> ${destinationCountry}<br/>
            <strong>Visa Category:</strong> ${visaCategory}
          </div>

          <div class="credential-container">
            <p style="margin: 0 0 10px; font-size: 13px; font-weight: 700; color: #800020;">YOUR ACTIVATION CREDENTIALS</p>
            <table style="width: 100%; border-collapse: collapse;">
              <tr>
                <td style="padding: 8px; text-align: center; width: 50%;">
                  <div style="background: #ffffff; border: 1px solid #e0c2c8; border-radius: 8px; padding: 10px 12px;">
                    <div style="font-size: 11px; text-transform: uppercase; color: #800020; font-weight: 700; letter-spacing: 0.8px;">Activation Token</div>
                    <div style="font-size: 20px; font-weight: 800; color: #800020; margin-top: 4px; letter-spacing: 1px;">${tokenDisplay}</div>
                  </div>
                </td>
                <td style="padding: 8px; text-align: center; width: 50%;">
                  <div style="background: #ffffff; border: 1px solid #e0c2c8; border-radius: 8px; padding: 10px 12px;">
                    <div style="font-size: 11px; text-transform: uppercase; color: #800020; font-weight: 700; letter-spacing: 0.8px;">6-Digit OTP</div>
                    <div style="font-size: 24px; font-weight: 800; color: #800020; margin-top: 4px; letter-spacing: 4px;">${inviteOtp}</div>
                  </div>
                </td>
              </tr>
            </table>
            <p style="margin: 10px 0 0; font-size: 12px; color: #5a4b4d;">Enter either your <strong>Email</strong> or <strong>Token</strong> along with the <strong>OTP</strong> to set your password.</p>
          </div>

          <div style="text-align: center; margin: 20px 0;">
            <a href="${activationLink}" class="btn">Activate Account Directly</a>
          </div>

          <p style="font-size: 12px; color: #6b5c5e; line-height: 1.5;">To activate manually in the app: Open the <strong>Visa Assist App</strong>, tap <strong>"Activate Client Account"</strong>, enter your token or email, enter the 6-digit OTP, and set your new password.</p>
        </div>
        <div class="footer">
          &copy; 2026 Visa Assist. Department of Software Engineering, University of Gujrat. All rights reserved.
        </div>
      </div>
    </body>
    </html>
  `;

  if (!transporter) {
    console.log('\n===========================================================');
    console.log(`[EMAIL DISPATCH SIMULATION (SMTP not configured in .env)]`);
    console.log(`From: Visa Assist <${senderEmail}>`);
    console.log(`To: ${toEmail} (${clientName})`);
    console.log(`Subject: ${subject}`);
    console.log(`Case Code: ${caseCode} | ${destinationCountry} (${visaCategory})`);
    console.log(`>>> ACTIVATION TOKEN: ${tokenDisplay} <<<`);
    console.log(`>>> OTP CODE: ${inviteOtp} <<<`);
    console.log(`>>> ACTIVATION LINK: ${activationLink} <<<`);
    console.log('===========================================================\n');
    return { success: true, simulated: true };
  }

  try {
    const info = await transporter.sendMail({
      from: `"Visa Assist Support" <${senderEmail}>`,
      to: toEmail,
      subject,
      text: plainTextContent,
      html: htmlContent,
    });
    console.log(`[Email Sent via SMTP]: MessageId=${info.messageId} to ${toEmail}`);
    return { success: true, simulated: false, messageId: info.messageId };
  } catch (error) {
    console.error(`[SMTP Send Error]:`, error.message);
    console.log(`[Fallback] Token: ${tokenDisplay} | OTP for ${toEmail}: ${inviteOtp}`);
    return { success: false, error: error.message };
  }
};

module.exports = {
  sendClientInvitationEmail,
};
