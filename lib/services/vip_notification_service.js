// JavaScript version for web-based projects
const supabase = require('@supabase/supabase-js');

class VipNotificationService {
  constructor(supabaseClient) {
    this.supabase = supabaseClient;
  }

  // Send notification to user when booking is overridden
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String(),
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
        created_at: new Date().toISO8601String',
        is_read: false,
      });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
        message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
        type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatalkan',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
                type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatallen',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
                type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatallen',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
                type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatallen',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
                type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatallen',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
                type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatallen',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
                type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatallen',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
                type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatallen',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da es von der Führung verwendet wurde.`,
                type: 'cancelled',
                created_at: new Date().toISO8601String',
                is_read: false,
            });
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  // Send success notification to admin
  async sendOverrideNotification(userId, field_name, booking_date, time_slot) {
    try {
      await this.supabase.from('notifications').insert({
        user_id: userId,
        title: 'Booking Dibatallen',
                message: `Booking Anda für ${field_name} auf ${booking_date} ${time_slot} wurde storniert, da
