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


def _base_template(gradient: str, tagline: str, body_content: str) -> str:
    """Base HTML template used by all emails."""
    return f"""
<!DOCTYPE html>
<html>
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1.0"></head>
<body style="margin:0; padding:20px; background:#f0f2f5; font-family:'Helvetica Neue',Arial,sans-serif;">
  <div style="max-width:600px; margin:0 auto; background:#ffffff; border-radius:16px; overflow:hidden; box-shadow:0 8px 32px rgba(0,0,0,0.12);">

    <!-- HEADER -->
    <div style="background:{gradient}; padding:44px 32px; text-align:center;">
      <div style="font-size:42px; margin-bottom:12px;">🎟️</div>
      <h1 style="color:white; margin:0; font-size:26px; font-weight:800; letter-spacing:-0.5px;">EventNest</h1>
      <p style="color:rgba(255,255,255,0.90); margin:10px 0 0; font-size:15px; font-weight:400;">{tagline}</p>
    </div>

    <!-- BODY -->
    <div style="padding:40px 32px;">
      {body_content}
    </div>

    <!-- FOOTER -->
    <div style="background:#f8f9fa; padding:24px 32px; text-align:center; border-top:1px solid #e9ecef;">
      <p style="color:#6c757d; font-size:13px; margin:0; font-weight:500;">© 2026 EventNest · San Jose, CA</p>
      <p style="color:#adb5bd; font-size:12px; margin:8px 0 0;">You received this email because of your EventNest account.</p>
    </div>

  </div>
</body>
</html>
"""


def _event_card(date: str, location: str, extra_rows: str = "", card_color: str = "#f3f0ff", border_color: str = "#667eea") -> str:
    """Reusable event details card."""
    return f"""
<div style="background:{card_color}; border-left:4px solid {border_color}; border-radius:8px; padding:20px 24px; margin:24px 0;">
  <div style="margin-bottom:10px;">
    <span style="font-size:16px;">📅</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Date:</strong> {date}</span>
  </div>
  <div style="margin-bottom:10px;">
    <span style="font-size:16px;">📍</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Location:</strong> {location}</span>
  </div>
  {extra_rows}
</div>
"""


def send_registration_confirmation(
    user_email: str,
    user_name: str,
    event_title: str,
    event_date: str,
    event_location: str,
    ticket_code: str,
    ticket_count: int,
    total_price: float,
):
    """Send a beautiful registration confirmation email."""
    price_display = "Free" if total_price == 0 else f"${total_price:.2f}"
    extra_rows = f"""
  <div style="margin-bottom:10px;">
    <span style="font-size:16px;">🎫</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Ticket Code:</strong>
      <code style="background:#e9ecef; padding:2px 8px; border-radius:4px; font-family:monospace; font-weight:700; color:#764ba2;">{ticket_code}</code>
    </span>
  </div>
  <div style="margin-bottom:10px;">
    <span style="font-size:16px;">🎟️</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Tickets:</strong> {ticket_count}</span>
  </div>
  <div>
    <span style="font-size:16px;">💳</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Total:</strong> {price_display}</span>
  </div>
"""
    card = _event_card(event_date, event_location, extra_rows, "#f3f0ff", "#667eea")

    body = f"""
<h2 style="color:#2d3748; font-size:22px; margin:0 0 8px; font-weight:700;">You're registered! 🎉</h2>
<p style="color:#718096; font-size:15px; margin:0 0 24px;">Hi <strong>{user_name}</strong>, your spot is confirmed for:</p>

<h3 style="color:#667eea; font-size:20px; margin:0 0 4px; font-weight:700;">{event_title}</h3>

{card}

<div style="background:#d4edda; border-radius:8px; padding:16px 20px; text-align:center; margin-top:24px;">
  <p style="color:#155724; font-size:15px; margin:0; font-weight:600;">✅ You're all set! We look forward to seeing you there.</p>
</div>
"""
    html = _base_template(
        "linear-gradient(135deg, #667eea 0%, #764ba2 100%)",
        "Your registration is confirmed!",
        body
    )
    return send_email(user_email, f"🎟️ Registration Confirmed: {event_title}", html)


def send_event_reminder(
    user_email: str,
    user_name: str,
    event_title: str,
    event_date: str,
    event_location: str,
    ticket_code: str,
):
    """Send a beautiful event reminder email."""
    extra_rows = f"""
  <div>
    <span style="font-size:16px;">🎫</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Your Ticket Code:</strong>
      <code style="background:#e9ecef; padding:2px 8px; border-radius:4px; font-family:monospace; font-weight:700; color:#0077b6;">{ticket_code}</code>
    </span>
  </div>
"""
    card = _event_card(event_date, event_location, extra_rows, "#e8f4fd", "#4facfe")

    body = f"""
<h2 style="color:#2d3748; font-size:22px; margin:0 0 8px; font-weight:700;">Don't forget — it's almost time! ⏰</h2>
<p style="color:#718096; font-size:15px; margin:0 0 24px;">Hi <strong>{user_name}</strong>, just a friendly reminder about your upcoming event:</p>

<h3 style="color:#0077b6; font-size:20px; margin:0 0 4px; font-weight:700;">{event_title}</h3>

{card}

<div style="background:#cce5ff; border-radius:8px; padding:16px 20px; text-align:center; margin-top:24px;">
  <p style="color:#004085; font-size:15px; margin:0; font-weight:600;">💙 Remember to bring your ticket code. See you there!</p>
</div>
"""
    html = _base_template(
        "linear-gradient(135deg, #4facfe 0%, #00f2fe 100%)",
        "Your event is coming up!",
        body
    )
    return send_email(user_email, f"⏰ Reminder: {event_title} is coming up!", html)


def send_event_cancellation(
    user_email: str,
    user_name: str,
    event_title: str,
    event_date: str,
    organizer_name: str,
):
    """Send a beautiful event cancellation email."""
    card = _event_card(event_date, f"Cancelled by {organizer_name}", "", "#fde8e8", "#f5576c")

    body = f"""
<h2 style="color:#2d3748; font-size:22px; margin:0 0 8px; font-weight:700;">Event Cancelled 😔</h2>
<p style="color:#718096; font-size:15px; margin:0 0 24px;">Hi <strong>{user_name}</strong>, we're sorry to inform you that the following event has been cancelled:</p>

<h3 style="color:#f5576c; font-size:20px; margin:0 0 4px; font-weight:700;">{event_title}</h3>

{card}

<div style="background:#f8d7da; border-radius:8px; padding:16px 20px; margin-top:24px;">
  <p style="color:#721c24; font-size:15px; margin:0; font-weight:600;">❌ Your registration has been automatically cancelled.</p>
  <p style="color:#721c24; font-size:14px; margin:8px 0 0;">If you paid for tickets, please contact the organizer for a refund.</p>
</div>
"""
    html = _base_template(
        "linear-gradient(135deg, #f093fb 0%, #f5576c 100%)",
        "An event has been cancelled",
        body
    )
    return send_email(user_email, f"❌ Event Cancelled: {event_title}", html)


def send_event_update(
    user_email: str,
    user_name: str,
    event_title: str,
    event_date: str,
    event_location: str,
    changes_summary: str,
):
    """Send a beautiful event update email."""
    card = _event_card(event_date, event_location, "", "#fff8e1", "#f7971e")

    body = f"""
<h2 style="color:#2d3748; font-size:22px; margin:0 0 8px; font-weight:700;">Event Details Updated 📝</h2>
<p style="color:#718096; font-size:15px; margin:0 0 24px;">Hi <strong>{user_name}</strong>, an event you're attending has been updated:</p>

<h3 style="color:#f7971e; font-size:20px; margin:0 0 4px; font-weight:700;">{event_title}</h3>

{card}

<div style="background:#fff3cd; border-left:4px solid #ffd200; border-radius:8px; padding:20px 24px; margin-top:24px;">
  <p style="color:#856404; font-size:14px; font-weight:700; margin:0 0 8px;">📋 What changed:</p>
  <p style="color:#856404; font-size:14px; margin:0;">{changes_summary}</p>
</div>

<p style="color:#718096; font-size:14px; margin:24px 0 0;">Please log in to EventNest to view the full updated event details.</p>
"""
    html = _base_template(
        "linear-gradient(135deg, #f7971e 0%, #ffd200 100%)",
        "An event you're attending has been updated",
        body
    )
    return send_email(user_email, f"📝 Event Updated: {event_title}", html)


def send_event_approval_notification(
    organizer_email: str,
    organizer_name: str,
    event_title: str,
    approved: bool,
    reason: str = "",
):
    """Notify organizer about event approval or rejection."""
    if approved:
        body = f"""
<h2 style="color:#2d3748; font-size:22px; margin:0 0 8px; font-weight:700;">Congratulations! 🎉</h2>
<p style="color:#718096; font-size:15px; margin:0 0 24px;">Hi <strong>{organizer_name}</strong>, great news about your event:</p>

<h3 style="color:#11998e; font-size:20px; margin:0 0 16px; font-weight:700;">{event_title}</h3>

<div style="background:#d4edda; border-left:4px solid #38ef7d; border-radius:8px; padding:20px 24px; margin-top:8px;">
  <p style="color:#155724; font-size:15px; font-weight:700; margin:0 0 8px;">✅ Your event has been approved!</p>
  <p style="color:#155724; font-size:14px; margin:0;">Your event is now live and accepting registrations. Attendees can discover and register for it on EventNest.</p>
</div>

<p style="color:#718096; font-size:14px; margin:24px 0 0;">Log in to EventNest to manage your event and view attendees.</p>
"""
        html = _base_template(
            "linear-gradient(135deg, #11998e 0%, #38ef7d 100%)",
            "Your event has been approved!",
            body
        )
        return send_email(organizer_email, f"✅ Event Approved: {event_title}", html)
    else:
        reason_block = ""
        if reason:
            reason_block = f"""
<div style="background:#f8d7da; border-left:4px solid #f45c43; border-radius:8px; padding:20px 24px; margin-top:16px;">
  <p style="color:#721c24; font-size:14px; font-weight:700; margin:0 0 8px;">📋 Reason provided:</p>
  <p style="color:#721c24; font-size:14px; margin:0;">{reason}</p>
</div>
"""
        body = f"""
<h2 style="color:#2d3748; font-size:22px; margin:0 0 8px; font-weight:700;">Event Not Approved 😔</h2>
<p style="color:#718096; font-size:15px; margin:0 0 24px;">Hi <strong>{organizer_name}</strong>, unfortunately your event was not approved:</p>

<h3 style="color:#eb3349; font-size:20px; margin:0 0 4px; font-weight:700;">{event_title}</h3>

{reason_block}

<div style="background:#fff3cd; border-radius:8px; padding:16px 20px; margin-top:24px;">
  <p style="color:#856404; font-size:14px; margin:0; font-weight:600;">💡 You may edit your event and resubmit it for approval.</p>
</div>

<p style="color:#718096; font-size:14px; margin:24px 0 0;">If you have questions, please contact the EventNest admin team.</p>
"""
        html = _base_template(
            "linear-gradient(135deg, #eb3349 0%, #f45c43 100%)",
            "Your event was not approved",
            body
        )
        return send_email(organizer_email, f"❌ Event Not Approved: {event_title}", html)


def send_admin_new_event_notification(
    admin_email: str,
    admin_name: str,
    event_title: str,
    organizer_name: str,
    organizer_email: str,
    event_date: str,
    event_location: str,
):
    """Notify admin that a new event is pending approval."""
    body = f"""
<h2 style="color:#2d3748; font-size:22px; margin:0 0 8px; font-weight:700;">New Event Submission 🔔</h2>
<p style="color:#718096; font-size:15px; margin:0 0 24px;">Hi <strong>{admin_name}</strong>, a new event has been submitted and is waiting for your review:</p>

<h3 style="color:#7F00FF; font-size:20px; margin:0 0 4px; font-weight:700;">{event_title}</h3>

<div style="background:#f3e8ff; border-left:4px solid #7F00FF; border-radius:8px; padding:20px 24px; margin:16px 0;">
  <div style="margin-bottom:10px;">
    <span style="font-size:16px;">👤</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Organizer:</strong> {organizer_name}</span>
  </div>
  <div style="margin-bottom:10px;">
    <span style="font-size:16px;">📧</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Email:</strong> {organizer_email}</span>
  </div>
  <div style="margin-bottom:10px;">
    <span style="font-size:16px;">📅</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Date:</strong> {event_date}</span>
  </div>
  <div>
    <span style="font-size:16px;">📍</span>
    <span style="color:#495057; font-size:14px; margin-left:8px;"><strong>Location:</strong> {event_location}</span>
  </div>
</div>

<div style="background:#e8d5ff; border-radius:8px; padding:16px 20px; text-align:center; margin-top:24px;">
  <p style="color:#4a0080; font-size:15px; margin:0; font-weight:600;">🔍 Please log in to the admin dashboard to approve or reject this event.</p>
</div>
"""
    html = _base_template(
        "linear-gradient(135deg, #7F00FF 0%, #E100FF 100%)",
        "A new event is waiting for your approval",
        body
    )
    return send_email(admin_email, f"🔔 New Event Pending Approval: {event_title}", html)


def send_event_update_to_attendees(
    attendees: list,
    event_title: str,
    event_date: str,
    event_location: str,
    changes_summary: str,
):
    """Send event update emails to a list of attendees."""
    for attendee in attendees:
        try:
            send_event_update(
                user_email=attendee["email"],
                user_name=attendee["first_name"],
                event_title=event_title,
                event_date=event_date,
                event_location=event_location,
                changes_summary=changes_summary,
            )
        except Exception as e:
            logger.error(f"Failed to send update email to {attendee.get('email')}: {e}")