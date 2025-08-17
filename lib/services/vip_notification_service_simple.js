// Simple JavaScript notification service for VIP Management
class VipNotificationService {
  constructor(supabaseClient) {
    this.supabase = supabaseClient;
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISOString(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
      return false;
    }
  }

  async sendOverrideNotification(userId, fieldName, bookingDate, timeSlot) {
    try {
      const { data, error } = await this.supabase
        .from('notifications')
        .insert({
          user_id: userId,
          title: 'Booking Dibatalkan',
          message: `Booking Anda untuk ${fieldName} pada ${bookingDate} ${timeSlot} dibatalkan karena digunakan oleh pimpinan.`,
          type: 'cancelled',
          created_at: new Date().toISO8601String(),
          is_read: false,
        });

      if (error) {
        console.error('Error sending override notification:', error);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Error sending override notification:', error);
