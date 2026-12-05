/* pregnancy_engine.vala
 *
 * Copyright 2026 oatbiscuit
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

public class Bloom.PregnancyEngine : GLib.Object {
    private Bloom.Database db;

    public PregnancyEngine () {
        this.db = Bloom.Database.get_instance ();
    }

    public int get_gestational_week (GLib.DateTime today) {
        var pregnancy = db.get_active_pregnancy ();
        if (pregnancy == null) return 0;

        var start = new GLib.DateTime.from_iso8601 (pregnancy["start_date"] + "T00:00:00Z", null);
        var start_midnight = new GLib.DateTime.local (
            start.get_year (), start.get_month (), start.get_day_of_month (), 0, 0, 0);
        var today_midnight = new GLib.DateTime.local (
            today.get_year (), today.get_month (), today.get_day_of_month (), 0, 0, 0);

        int days = (int) (today_midnight.difference (start_midnight) / TimeSpan.DAY);
        return days / 7;
    }

    public int get_gestational_day (GLib.DateTime today) {
        var p = db.get_active_pregnancy ();
        if (p == null) return 0;

        var start = new GLib.DateTime.from_iso8601 (p["start_date"] + "T00:00:00Z", null);
        var start_midnight = new GLib.DateTime.local (
            start.get_year (), start.get_month (), start.get_day_of_month (), 0, 0, 0);
        var today_midnight = new GLib.DateTime.local (
            today.get_year (), today.get_month (), today.get_day_of_month (), 0, 0, 0);

        return (int) (today_midnight.difference (start_midnight) / TimeSpan.DAY);
    }

    public string get_trimester_label (GLib.DateTime today) {
        int week = get_gestational_week (today);

        if (week < 0) return _("Not started");
        if (week <= 13) return _("First Trimester");
        if (week <= 27) return _("Second Trimester");
        if (week <= 40) return _("Third Trimester");

        return _("Post-term");
    }

    public int get_days_until (GLib.DateTime today) {
        var p = db.get_active_pregnancy ();
        if (p == null) return 0;

        var due = new GLib.DateTime.from_iso8601 (p["due_date"] + "T00:00:00Z", null);
        var due_midnight = new GLib.DateTime.local (
            due.get_year (), due.get_month (), due.get_day_of_month (), 0, 0, 0);
        var today_midnight = new GLib.DateTime.local (
            today.get_year (), today.get_month (), today.get_day_of_month (), 0, 0, 0);

        return (int) (due_midnight.difference (today_midnight) / TimeSpan.DAY);
    }

    public static GLib.DateTime calculate_due_date (GLib.DateTime lmp) {
        return lmp.add_days (280);
    }
}
