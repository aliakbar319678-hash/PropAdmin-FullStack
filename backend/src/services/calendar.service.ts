import { AppError } from '../middleware/errorHandler';

export class CalendarService {
  static async createEvent(data: {
    title: string;
    description?: string;
    startDate: string;
    endDate: string;
    attendees?: string[];
    location?: string;
  }) {
    // Placeholder for Google Calendar API integration
    // Requires OAuth2 setup with googleapis package
    console.log('Creating calendar event:', data);
    return {
      eventId: `evt_${Date.now()}`,
      status: 'confirmed',
      htmlLink: `https://calendar.google.com/calendar/event?eid=placeholder`,
      createdAt: new Date().toISOString(),
    };
  }

  static async generateGoogleCalendarLink(data: { title: string; startDate: string; endDate: string; location?: string }) {
    const params = new URLSearchParams({
      action: 'TEMPLATE',
      text: data.title,
      dates: `${data.startDate.replace(/[-:]/g, '')}/${data.endDate.replace(/[-:]/g, '')}`,
      location: data.location || '',
    });
    return `https://calendar.google.com/calendar/render?${params.toString()}`;
  }

  static async getEvents(userId: string, role: string) {
    const { query } = require('../db');
    let events: any[] = [];
    
    // Leases events
    let leasesSql = '';
    if (role === 'tenant') {
      leasesSql = `SELECT id, start_date, end_date FROM leases WHERE tenant_id = $1`;
    } else {
      leasesSql = `SELECT id, start_date, end_date FROM leases WHERE landlord_id = $1`;
    }
    const leasesRes = await query(leasesSql, [userId]);
    leasesRes.rows.forEach((l: any) => {
      events.push({
        id: `lease_start_${l.id}`,
        title: 'Lease Start',
        date: l.start_date,
        type: 'lease_start'
      });
      events.push({
        id: `lease_end_${l.id}`,
        title: 'Lease End',
        date: l.end_date,
        type: 'lease_end'
      });
    });

    // Work orders (maintenance) events
    let woSql = '';
    if (role === 'tenant') {
      woSql = `SELECT id, title, scheduled_date FROM work_orders WHERE tenant_id = $1 AND scheduled_date IS NOT NULL`;
    } else {
      woSql = `SELECT id, title, scheduled_date FROM work_orders WHERE landlord_id = $1 AND scheduled_date IS NOT NULL`;
    }
    const woRes = await query(woSql, [userId]);
    woRes.rows.forEach((wo: any) => {
      events.push({
        id: `maintenance_${wo.id}`,
        title: `Maintenance: ${wo.title}`,
        date: wo.scheduled_date,
        type: 'maintenance'
      });
    });

    return events;
  }
}
