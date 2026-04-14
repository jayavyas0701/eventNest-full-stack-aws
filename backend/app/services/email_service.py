"""Email / notification service using SendGrid (or console fallback)."""
import os
import logging

logger = logging.getLogger(__name__)

SENDGRID_API_KEY = os.getenv("SENDGRID_API_KEY", "")
FROM_EMAIL = os.getenv("SENDGRID_FROM_EMAIL", "noreply@eventnest.com")


def send_email(to_email: str, subject: str, html_content: str):
    """Send an email via SendGrid. Falls back to console logging in dev."""
    if not SENDGRID_API_KEY:
        logger.info(f"[EMAIL MOCK] To: {to_email} | Subject: {subject}")
        logger.debug(f"[EMAIL MOCK] Body: {html_content[:200]}...")
        return True

    try:
        from sendgrid import SendGridAPIClient
        from sendgrid.helpers.mail import Mail

        message = Mail(
            from_email=FROM_EMAIL,
            to_emails=to_email,
            subject=subject,
            html_content=html_content,
        )
        sg = SendGridAPIClient(SENDGRID_API_KEY)
        response = sg.send(message)
        logger.info(f"Email sent to {to_email}, status: {response.status_code}")
        return response.status_code in (200, 201, 202)
    except Exception as e:
        logger.error(f"Failed to send email to {to_email}: {e}")
        return False


def send_registration_confirmation(user_email: str, user_name: str, event_title: str, event_date: str):
    """Send a registration confirmation email."""
    html = f"""
    <div style="font-family: sans-serif; max-width: 600px; margin: 0 auto;">
        <h2>You're registered! 🎉</h2>
        <p>Hi {user_name},</p>
        <p>Your registration for <strong>{event_title}</strong> is confirmed.</p>
        <p><strong>Date:</strong> {event_date}</p>
        <p>We look forward to seeing you there!</p>
        <hr>
        <p style="color: #888; font-size: 12px;">EventNest — Your event platform</p>
    </div>
    """
    return send_email(user_email, f"Registration Confirmed: {event_title}", html)


def send_event_reminder(user_email: str, user_name: str, event_title: str, event_date: str):
    """Send an event reminder email."""
    html = f"""
    <div style="font-family: sans-serif; max-width: 600px; margin: 0 auto;">
        <h2>Reminder: {event_title} is coming up!</h2>
        <p>Hi {user_name},</p>
        <p>Just a reminder that <strong>{event_title}</strong> is happening on <strong>{event_date}</strong>.</p>
        <p>Don't forget to mark your calendar!</p>
        <hr>
        <p style="color: #888; font-size: 12px;">EventNest — Your event platform</p>
    </div>
    """
    return send_email(user_email, f"Reminder: {event_title}", html)


def send_event_approval_notification(organizer_email: str, organizer_name: str, event_title: str, approved: bool, reason: str = ""):
    """Notify organizer about event approval/rejection."""
    status = "Approved ✅" if approved else "Rejected ❌"
    extra = f"<p><strong>Reason:</strong> {reason}</p>" if not approved and reason else ""
    html = f"""
    <div style="font-family: sans-serif; max-width: 600px; margin: 0 auto;">
        <h2>Event {status}</h2>
        <p>Hi {organizer_name},</p>
        <p>Your event <strong>{event_title}</strong> has been <strong>{'approved' if approved else 'rejected'}</strong>.</p>
        {extra}
        <hr>
        <p style="color: #888; font-size: 12px;">EventNest — Your event platform</p>
    </div>
    """
    return send_email(organizer_email, f"Event {status}: {event_title}", html)
