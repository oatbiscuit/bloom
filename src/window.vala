/* window.vala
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

[GtkTemplate (ui = "/io/github/oatbiscuit/bloom/ui/window.ui")]
public class Bloom.Window : Adw.ApplicationWindow {
    [GtkChild] private unowned Adw.ViewSwitcher view_switcher;
    [GtkChild] private unowned Adw.ViewStack view_stack;

    [GtkChild] private unowned Gtk.Button quick_add_btn;

    [GtkChild] private unowned Adw.ToastOverlay toast_overlay;
    [GtkChild] private unowned Gtk.Button prev_month_btn;
    [GtkChild] private unowned Gtk.Button next_month_btn;
    [GtkChild] private unowned Gtk.MenuButton jump_to_date_btn;
    [GtkChild] private unowned Gtk.Calendar jump_calendar;
    [GtkChild] private unowned Gtk.Label month_label;
    [GtkChild] private unowned Gtk.Grid calendar_grid;
    [GtkChild] private unowned Adw.ActionRow cycle_day_row;
    [GtkChild] private unowned Adw.ActionRow next_period_row;

    [GtkChild] private unowned Gtk.DropDown year_dropdown;
    [GtkChild] private unowned Gtk.DrawingArea heatmap_area;
    [GtkChild] private unowned Gtk.DrawingArea symptom_chart_area;
    [GtkChild] private unowned Gtk.Label symptom_empty_label;
    [GtkChild] private unowned Adw.ActionRow avg_cycle_row;
    [GtkChild] private unowned Adw.ActionRow med_cycle_row;
    [GtkChild] private unowned Adw.ActionRow avg_period_row;
    [GtkChild] private unowned Adw.ActionRow med_period_row;
    [GtkChild] private unowned Adw.ActionRow total_cycles_row;
    [GtkChild] private unowned Adw.ActionRow all_time_cycle_row;
    [GtkChild] private unowned Adw.ActionRow all_time_period_row;
    [GtkChild] private unowned Gtk.Label regularity_label;
    
    [GtkChild] private unowned Gtk.SearchEntry search_notes_entry;
    [GtkChild] private unowned Gtk.MenuButton start_date_btn;
    [GtkChild] private unowned Gtk.MenuButton end_date_btn;
    [GtkChild] private unowned Gtk.Calendar start_calendar;
    [GtkChild] private unowned Gtk.Calendar end_calendar;
    [GtkChild] private unowned Gtk.Button clear_dates_btn;
    [GtkChild] private unowned Adw.StatusPage empty_page;
    [GtkChild] private unowned Adw.PreferencesGroup notes_group;

    [GtkChild] private unowned Adw.StatusPage preg_empty_page;
    [GtkChild] private unowned Gtk.Button start_preg_btn;
    [GtkChild] private unowned Gtk.Box preg_active_box;
    [GtkChild] private unowned Adw.ActionRow lmp_row;
    [GtkChild] private unowned Adw.ActionRow gestational_age_row;
    [GtkChild] private unowned Adw.ActionRow trimester_row;
    [GtkChild] private unowned Adw.ActionRow due_date_row;
    [GtkChild] private unowned Adw.ActionRow days_until_due_row;
    [GtkChild] private unowned Gtk.Button edit_lmp_btn;
    [GtkChild] private unowned Gtk.Button end_preg_btn;
    [GtkChild] private unowned Adw.PreferencesGroup preg_history_group;

    private GLib.DateTime current_month;
    private Bloom.Database db;
    private Bloom.CycleEngine engine;
    private Bloom.PregnancyEngine preg_engine;
    private GLib.Settings settings;
    private string? active_start_date = null;
    private string? active_end_date = null;

    private Gee.ArrayList<Adw.ActionRow> history_rows = new Gee.ArrayList<Adw.ActionRow> ();

    construct {
        db = Bloom.Database.get_instance();
        engine = new Bloom.CycleEngine ();
        preg_engine = new Bloom.PregnancyEngine ();
        this.settings = new GLib.Settings ("io.github.oatbiscuit.bloom");

        view_switcher.stack = view_stack;

        calendar_grid.add_css_class ("calendar_grid");

        view_stack.notify["visible-child"].connect (() => {
            bool is_calendar = (view_stack.visible_child_name == "calendar");
            bool is_notes = (view_stack.visible_child_name == "notes");
            bool is_pregnancy = (view_stack.visible_child_name == "pregnancy");

            prev_month_btn.visible = is_calendar;
            next_month_btn.visible = is_calendar;
            jump_to_date_btn.visible = is_calendar;
            month_label.visible = is_calendar;

            if (view_stack.visible_child_name == "insights") {
                update_insights ();
            } else if (is_notes) {
                update_notes_view (search_notes_entry.text);
            } else if (is_pregnancy) {
                update_pregnancy_view ();
            }
        });
        
        search_notes_entry.search_changed.connect (() => {
            update_notes_view (search_notes_entry.text);
        });

        quick_add_btn.clicked.connect (() => {
            var today = new GLib.DateTime.now_local ();
            on_day_clicked (today);
        });

        start_calendar.day_selected.connect (() => {
            var date = start_calendar.get_date ();
            active_start_date = date.format ("%Y-%m-%d");
            start_date_btn.label = date.format ("%b %e");
            start_date_btn.popover.popdown ();
            update_notes_view (search_notes_entry.text);
        });

        end_calendar.day_selected.connect (() => {
            var date = end_calendar.get_date ();
            active_end_date = date.format ("%Y-%m-%d");
            end_date_btn.label = date.format ("%b %e");
            end_date_btn.popover.popdown ();
            update_notes_view (search_notes_entry.text);
        });

        clear_dates_btn.clicked.connect (() => {
            active_start_date = null;
            active_end_date = null;
            start_date_btn.label = _("Start Date");
            end_date_btn.label = _("End Date");
            update_notes_view (search_notes_entry.text);
        });

        prev_month_btn.clicked.connect (() => {
            current_month = current_month.add_months (-1);
            rebuild_grid ();
        });

        next_month_btn.clicked.connect (() => {
            current_month = current_month.add_months (1);
            rebuild_grid ();
        });

        jump_calendar.day_selected.connect (() => {
            var selected_date = jump_calendar.get_date ();
            
            current_month = new GLib.DateTime.local (
                selected_date.get_year (),
                selected_date.get_month (),
                1, 0, 0, 0
            );

            rebuild_grid ();

            jump_to_date_btn.popover.popdown ();
        });

        heatmap_area.set_draw_func (draw_heatmap);
        symptom_chart_area.set_draw_func (draw_symptom_chart);

        var years = db.get_years_with_data ();
        var year_strings = new Gtk.StringList (null);
        foreach (int y in years) {
            year_strings.append (y.to_string ());
        }
        year_dropdown.model = year_strings;

        year_dropdown.notify["selected"].connect (() => {
            heatmap_area.queue_draw ();
        });

        current_month = new GLib.DateTime.now_local ();

        start_preg_btn.clicked.connect (() => {
            var starts = engine.get_cycle_start_dates ();

            if (starts.size == 0) {
                var toast = new Adw.Toast (_("Please log a period on the calendar first to calculate a due date."));
                toast_overlay.add_toast (toast);
                return;
            }

            var lmp = starts.last ();
            var due_date = preg_engine.calculate_due_date (lmp);

            db.start_pregnancy (lmp.format ("%Y-%m-%d"), due_date.format ("%Y-%m-%d"));
            update_pregnancy_view ();
            update_cycle_info ();
        });

        edit_lmp_btn.clicked.connect (() => {
            var preg = db.get_active_pregnancy ();
            if (preg == null) return;

            var dialog = new Adw.Dialog ();
            dialog.title = _("Adjust LMP Date");
            dialog.content_width = 360;

            var box = new Gtk.Box (Gtk.Orientation.VERTICAL, 12);
            box.margin_top = box.margin_bottom = 16;
            box.margin_start = box.margin_end = 16;

            var label = new Gtk.Label (_("Select the first day of your last menstrual period:"));
            label.wrap = true;
            label.xalign = 0;

            var calendar = new Gtk.Calendar ();

            var lmp = new GLib.DateTime.from_iso8601 (preg["start_date"] + "T00:00:00Z", null);
            calendar.date = lmp;

            var save_btn = new Gtk.Button.with_label (_("Save Changes"));
            save_btn.add_css_class ("suggested-action");

            save_btn.clicked.connect (() => {
                var new_lmp = calendar.get_date ();
                var new_due = preg_engine.calculate_due_date (new_lmp);

                db.start_pregnancy (new_lmp.format ("%Y-%m-%d"), new_due.format ("%Y-%m-%d"));

                dialog.close ();
                update_pregnancy_view ();
            });

            box.append (label);
            box.append (calendar);
            box.append (save_btn);

            dialog.child = box;
            dialog.present (this);
        });

        end_preg_btn.clicked.connect (() => {
            var dialog = new Adw.Dialog ();
            dialog.title = _("End Pregnancy");
            dialog.content_width = 360;

            var box = new Gtk.Box (Gtk.Orientation.VERTICAL, 12);
            box.margin_top = box.margin_bottom = 16;
            box.margin_start = box.margin_end = 16;

            var label = new Gtk.Label (_("Select the date the pregnancy ended:"));
            label.wrap = true;
            label.xalign = 0;

            var calendar = new Gtk.Calendar ();
            var today = new GLib.DateTime.now_local ();

            calendar.date = today;

            var end_btn = new Gtk.Button.with_label (_("End Pregnancy"));
            end_btn.add_css_class ("destructive-action");

            end_btn.clicked.connect (() => {
                var selected_date = calendar.get_date ();
                var now = new GLib.DateTime.now_local ();
                var date_str = selected_date.format ("%Y-%m-%d");

                if (selected_date.compare (now) > 0) {
                    var toast = new Adw.Toast (_("End date cannot be in the future."));
                    toast_overlay.add_toast (toast);
                    return;
                }

                db.end_pregnancy (date_str, "completed");

                dialog.close ();
                update_pregnancy_view ();
                rebuild_grid ();

                var toast = new Adw.Toast (_("Pregnancy marked as ended."));
                toast_overlay.add_toast (toast);
            });

            box.append (label);
            box.append (calendar);
            box.append (end_btn);

            dialog.child = box;
            dialog.present (this);
        });

        rebuild_grid ();
    }

    public Window (Gtk.Application app) {
        Object (application: app);

        ActionEntry[] win_actions = {
            { "quick-add", this.on_quick_add_action },
            { "curr-month", this.on_curr_month_action },
            { "prev-month", this.on_prev_month_action },
            { "next-month", this.on_next_month_action },
            { "search-notes", this.on_search_notes_action },
            { "switch-calendar", this.on_switch_calendar_action },
            { "switch-insights", this.on_switch_insights_action },
            { "switch-notes", this.on_switch_notes_action },
            { "switch-pregnancy", this.on_switch_pregnancy_action },
        };
        this.add_action_entries (win_actions, this);

        this.application.set_accels_for_action ("win.quick-add", { "<primary>n" });
        this.application.set_accels_for_action ("win.curr-month", { "<primary>t" });
        this.application.set_accels_for_action ("win.prev-month", { "<primary>Left" });
        this.application.set_accels_for_action ("win.next-month", { "<primary>Right" });
        this.application.set_accels_for_action ("win.search-notes", { "<primary>f" });
        this.application.set_accels_for_action ("win.switch-calendar", { "<primary>1" });
        this.application.set_accels_for_action ("win.switch-insights", { "<primary>2" });
        this.application.set_accels_for_action ("win.switch-notes", { "<primary>3" });
        this.application.set_accels_for_action ("win.switch-pregnancy", { "<primary>4" });
    }

    public void rebuild_grid () {
        Gtk.Widget? child = calendar_grid.get_first_child ();

        while (child != null) {
            var next = child.get_next_sibling ();
            calendar_grid.remove (child);
            child = next;
        }

        update_month_label ();
        update_cycle_info ();

        string week_start = settings.get_string ("week-start-day");
        bool is_sunday_start = (week_start == "sunday");

        string[] day_names;

        if (is_sunday_start) {
            day_names = { _("Sun"), _("Mon"), _("Tues"), _("Wed"), _("Thu"), _("Fri"), _("Sat") };
        } else {
            day_names = { _("Mon"), _("Tues"), _("Wed"), _("Thu"), _("Fri"), _("Sat"), _("Sun") };
        }

        for (int col = 0; col < 7; col++) {
            var label = new Gtk.Label (day_names[col]);
            label.add_css_class ("dim-label");
            label.add_css_class ("caption");
            calendar_grid.attach (label, col, 0, 1, 1);
        }

        var first = new GLib.DateTime.local (
            current_month.get_year (),
            current_month.get_month (),
            1, 0, 0, 0
        );

        int weekday = first.get_day_of_week ();
        int offset;

        if (is_sunday_start) {
            offset = weekday % 7;
        } else {
            offset = weekday - 1;
        }

        var grid_start = first.add_days (-offset);

        var predicted_periods = new Gee.ArrayList<string> ();
        var predicted_ovulations = new Gee.ArrayList<string> ();

        if (!db.has_active_pregnancy ()) {
            predicted_periods = engine.get_predicted_periods (current_month);
            predicted_ovulations = engine.get_predicted_ovulation (current_month);
        }
        var pregnancy_ends = db.get_pregnancy_end_dates ();

        var day = grid_start;
        for (int row = 1; row <= 6; row++) {
            for (int col = 0; col < 7; col++) {
                var btn = new Gtk.Button.with_label (day.get_day_of_month ().to_string ());
                btn.add_css_class ("flat");
                btn.hexpand = false;
                btn.vexpand = true;
                btn.halign = Gtk.Align.CENTER;
                btn.valign = Gtk.Align.CENTER;
                btn.width_request = 64;
                btn.height_request = 64;

                var date_string = day.format ("%Y-%m-%d");
                bool is_actual_period = is_period_day (day);
                bool is_pregnancy_end = pregnancy_ends.contains (date_string);
                var tooltip_lines = new Gee.ArrayList<string> ();
                tooltip_lines.add (day.format ("%B %d, %Y"));

                if (day.get_month () != current_month.get_month ()) {
                    btn.add_css_class ("dim-label");
                }

                if (is_actual_period) {
                    int flow = db.get_log (date_string, "flow");
                    if (flow == 1) btn.add_css_class ("spotting_day");
                    else if (flow == 2) btn.add_css_class ("light_day");
                    else if (flow == 4) btn.add_css_class ("heavy_day");
                    else btn.add_css_class ("period_day");
                    tooltip_lines.add (_("Period Day"));
                } else if (predicted_periods.contains (date_string)) {
                    btn.add_css_class ("predicted_period_day");
                    tooltip_lines.add (_("Predicted Period"));
                }

                if (predicted_ovulations.contains (date_string)) {
                    btn.add_css_class ("ovulation_day");
                    tooltip_lines.add (_("Predicted Ovulation"));
                }

                if (is_pregnancy_end) {
                    btn.add_css_class ("pregnancy_end_day");
                    tooltip_lines.add (_("Pregnancy Ended"));
                }

                if (is_today (day)) {
                    btn.add_css_class ("today");
                    tooltip_lines.add (_("Today"));
                }

                btn.tooltip_text = string.joinv ("\n", tooltip_lines.to_array ());

                var captured = day;
                btn.clicked.connect (() => on_day_clicked (captured));

                calendar_grid.attach (btn, col, row, 1, 1);
                day = day.add_days (1);
            }
        }
    }

    private bool is_today (GLib.DateTime d) {
        var now = new GLib.DateTime.now_local ();
        return d.format ("%Y-%m-%d") == now.format ("%Y-%m-%d");
    }

    private bool is_period_day (GLib.DateTime d) {
        string date_string = d.format ("%Y-%m-%d");

        return db.get_log (date_string, "is_period") == 1;
    }

    private void update_month_label () {
        month_label.label = current_month.format ("%B %Y");
    }

    private void update_cycle_info () {
        var today = new GLib.DateTime.now_local ();

        if (db.has_active_pregnancy ()) {
            cycle_day_row.subtitle = _("Currently Pregnant");
            next_period_row.subtitle = _("Tracking paused");
            return;
        }

        int cycle_day = engine.get_current_cycle_day (today);
        var next_period = engine.get_next_period_date ();

        if (cycle_day == 0) {
            cycle_day_row.subtitle = _("No data logged yet");
            next_period_row.subtitle = _("Log your first period to see predictions");
            return;
        }
        
        bool is_actually_bleeding = is_period_day (today);
        string phase;

        if (is_actually_bleeding) {
            phase = _("Menstruation");
        } else {
            int period_length = engine.get_median_period_length ();
            int cycle_length = engine.get_median_cycle_length ();
            int luteal_length = settings.get_int ("custom-luteal-phase");
            if (luteal_length <= 0) luteal_length = 14;

            phase = get_cycle_phase (cycle_day, period_length, cycle_length, luteal_length);
        }

        cycle_day_row.subtitle = _(@"Day $cycle_day ($phase)");

        if (next_period != null) {
            var diff = next_period.difference (today);
            int days_until = (int) (diff / TimeSpan.DAY);

            string date_str = next_period.format ("%B %d");

            if (days_until < 0) {
                next_period_row.subtitle = _("Expected. Log it when it starts.");
            } else if (days_until == 0) {
                next_period_row.subtitle = _("Expected today");
            } else {
                next_period_row.subtitle = _(@"$date_str (in $days_until days)");
            }
        } else {
            next_period_row.subtitle = _("Unknown");
        }
    }

    private void update_insights () {
        int avg_cycle = engine.get_average_cycle_length ();
        int med_cycle = engine.get_median_cycle_length ();
        int avg_period = engine.get_average_period_length ();
        int med_period = engine.get_median_period_length ();

        var starts = engine.get_cycle_start_dates ();
        int total_cycles = starts.size;

        avg_cycle_row.subtitle = _(@"$avg_cycle days");
        med_cycle_row.subtitle = _(@"$med_cycle days");
        avg_period_row.subtitle = _(@"$avg_period days");
        med_period_row.subtitle = _(@"$med_period days");
        total_cycles_row.subtitle = _(@"$total_cycles");

        int all_time_avg_cycle = engine.get_all_time_average_cycle_length ();
        int all_time_avg_period = engine.get_all_time_average_period_length ();
        all_time_cycle_row.subtitle = _(@"$all_time_avg_cycle days");
        all_time_period_row.subtitle = _(@"$all_time_avg_period days");

        string reg_text = engine.get_regularity_label ();
        regularity_label.label = reg_text;

        regularity_label.remove_css_class ("success");
        regularity_label.remove_css_class ("warning");
        regularity_label.remove_css_class ("error");
        regularity_label.remove_css_class ("dim-label");

        symptom_chart_area.queue_draw ();

        if (reg_text == _("Very Regular")) {
            regularity_label.add_css_class ("success");
            regularity_label.add_css_class ("caption");
        } else if (reg_text == _("Regular")) {
            regularity_label.add_css_class ("caption");
        } else if (reg_text == _("Irregular")) {
            regularity_label.add_css_class ("warning");
            regularity_label.add_css_class ("caption");
        } else {
            regularity_label.add_css_class ("dim-label");
            regularity_label.add_css_class ("caption");
        }

        if (total_cycles == 0) {
            avg_cycle_row.subtitle = _("No data yet");
            med_cycle_row.subtitle = _("No data yet");
            avg_period_row.subtitle = _("No data yet");
            med_period_row.subtitle = _("No data yet");
            all_time_cycle_row.subtitle = _("No data yet");
            all_time_period_row.subtitle = _("No data yet");
            total_cycles_row.subtitle = _("0");
            regularity_label.label = _("Not enough data");
            regularity_label.remove_css_class ("success");
            regularity_label.remove_css_class ("warning");
            regularity_label.add_css_class ("dim-label");
        }
    }
    
    private Gee.ArrayList<Adw.ActionRow> note_rows = new Gee.ArrayList<Adw.ActionRow> ();

    private void update_notes_view (string search_term) {
        foreach (var row in note_rows) {
            notes_group.remove (row);
        }
        note_rows.clear ();

        var notes_map = db.search_notes (search_term, active_start_date, active_end_date);

        if (notes_map.size == 0) {
            empty_page.visible = true;
            notes_group.visible = false;

            if (search_term != "") {
                empty_page.title = _("No matching notes");
                empty_page.description = _("Try a different search term.");
            } else {
                empty_page.title = _("No notes yet");
                empty_page.description = _("Your notes will appear here. Click a day on the calendar to add a note.");
            }
            return;
        }

        empty_page.visible = false;
        notes_group.visible = true;

        foreach (var entry in notes_map.entries) {
            string date_str = entry.key;
            string note = entry.value;

            var dt = new GLib.DateTime.from_iso8601 (date_str + "T00:00:00", new GLib.TimeZone.local ());
            string formatted_date = dt.format ("%B %e, %Y");

            var row = new Adw.ActionRow () {
                title = formatted_date,
                subtitle = note,
                activatable = true
            };

            row.activated.connect (() => {
                current_month = new GLib.DateTime.local (
                    dt.get_year (), dt.get_month (), 1, 0, 0, 0
                );
                view_stack.visible_child_name = "calendar";
                rebuild_grid ();
                on_day_clicked (dt);
            });

            notes_group.add (row);
            note_rows.add (row);
        }
    }

    private void on_day_clicked (GLib.DateTime date) {
        var dialog = new Bloom.DayDialog (date);
        dialog.closed.connect (() => {
            rebuild_grid ();

            if (dialog.data_changed) {
                string date_str = date.format ("%B %d, %Y");
                string date_iso = date.format ("%Y-%m-%d");

                var toast = new Adw.Toast (_(@"Changes saved for $date_str")) {
                    timeout = 5,
                    button_label = _("Undo")
                };

                var undo_action = new GLib.SimpleAction ("undo", null);
                undo_action.activate.connect (() => {
                    if (dialog.undo_snapshot != null) {
                        db.restore_day_log (date_iso, dialog.undo_snapshot);
                        rebuild_grid ();

                        var undo_toast = new Adw.Toast (_("Changes reverted"));
                        undo_toast.timeout = 2;
                        toast_overlay.add_toast (undo_toast);
                    }
                });

                this.add_action (undo_action);
                toast.action_name = "win.undo";

                toast_overlay.add_toast (toast);
            }
        });
        dialog.present (this);
    }
    
    private void on_quick_add_action () {
        var today = new GLib.DateTime.now_local ();
        on_day_clicked (today);
    }

    private void on_curr_month_action () {
        var now = new GLib.DateTime.now_local ();
        current_month = new GLib.DateTime.local (now.get_year (), now.get_month (), 1, 0, 0, 0);
        view_stack.visible_child_name = "calendar";
        rebuild_grid ();
    }

    private void on_prev_month_action () {
        current_month = current_month.add_months (-1);
        rebuild_grid ();
    }

    private void on_next_month_action () {
        current_month = current_month.add_months (1);
        rebuild_grid ();
    }

    private void on_search_notes_action () {
        view_stack.visible_child_name = "notes";
        search_notes_entry.grab_focus ();
    }

    private void on_switch_calendar_action () {
        view_stack.visible_child_name = "calendar";
    }

    private void on_switch_insights_action () {
        view_stack.visible_child_name = "insights";
    }

    private void on_switch_notes_action () {
        view_stack.visible_child_name = "notes";
    }

    private void on_switch_pregnancy_action () {
        view_stack.visible_child_name = "pregnancy";
    }

    private string get_cycle_phase (int cycle_day, int period_length, int cycle_length, int luteal_length) {
        int ovulation_day = cycle_length - luteal_length;

        if (cycle_day <= period_length) {
            return _("Menstruation");
        } else if (cycle_day < ovulation_day) {
            return _("Follicular");
        } else if (cycle_day == ovulation_day) {
            return _("Ovulation");
        } else {
            return _("Luteal");
        }
    }
    
    private void draw_heatmap (Gtk.DrawingArea area, Cairo.Context cr, int width, int height) {
        uint year_idx = year_dropdown.selected;
        if (year_idx == Gtk.INVALID_LIST_POSITION) return;
        
        var string_obj = year_dropdown.selected_item as Gtk.StringObject;
        if (string_obj == null) return;
        string year_str = string_obj.get_string ();
        int year = int.parse (year_str);

        var period_data = db.get_year_period_days (year);
        var flow_data = db.get_year_flow_days (year);
        var ovulation_data = db.get_year_ovulation_days (year);
        var pregnancy_ends = db.get_pregnancy_end_dates ();

        int num_cols = 53; 
        int spacing = 2; 
        
        int cell_size = (int) (((double) width - (num_cols - 1) * spacing) / num_cols);
        if (cell_size > 16) cell_size = 16;
        if (cell_size < 6) cell_size = 6;

        var start_date = new GLib.DateTime.local (year, 1, 1, 0, 0, 0);
        int start_weekday = start_date.get_day_of_week ();
        int start_offset = start_weekday - 1;

        double start_y = 20.0; 

        cr.set_source_rgba (0.5, 0.5, 0.5, 1.0);
        cr.select_font_face ("Sans", Cairo.FontSlant.NORMAL, Cairo.FontWeight.NORMAL);
        cr.set_font_size (10);

        int last_label_week = -3;
        
        for (int m = 1; m <= 12; m++) {
            var month_date = new GLib.DateTime.local (year, m, 1, 0, 0, 0);
            var diff = month_date.difference (start_date);
            int days_since_start = (int) (diff / TimeSpan.DAY);
            int week = (days_since_start + start_offset) / 7;
            
            if (week - last_label_week >= 3) {
                string month_name = month_date.format ("%b");
                double x = week * (cell_size + spacing);
                
                cr.move_to (x, 10);
                cr.show_text (month_name);
                
                last_label_week = week;
            }
        }

        for (int i = 0; i < 365; i++) {
            var current_date = start_date.add_days (i);
            string date_str = current_date.format ("%Y-%m-%d");

            int week = (i + start_offset) / 7;
            int day = (i + start_offset) % 7;

            double x = week * (cell_size + spacing);
            double y = start_y + (day * (cell_size + spacing));

            bool is_period = period_data.has_key (date_str);
            bool is_ovulation = ovulation_data.has_key (date_str);
            bool is_pregnancy_end = pregnancy_ends.contains (date_str);

            if (is_pregnancy_end) {
                cr.set_source_rgb (0.2000, 0.8196, 0.4784); // Green (#33d17a)
            } else if (is_period) {
                int flow = flow_data.has_key (date_str) ? flow_data[date_str] : 0;
                if (flow == 1) {
                    cr.set_source_rgb (0.98, 0.75, 0.78); // #fac0c7
                } else if (flow == 2) {
                    cr.set_source_rgb (0.96, 0.55, 0.60); // #f58c99
                } else if (flow == 3) {
                    cr.set_source_rgb (0.88, 0.11, 0.14); // #e01c24
                } else if (flow == 4) {
                    cr.set_source_rgb (0.55, 0.04, 0.10); // #8c0a1a
                } else {
                    cr.set_source_rgb (0.88, 0.11, 0.14); // #e01c24
                }
            } else if (is_ovulation) {
                cr.set_source_rgb (0.56, 0.25, 0.67);
            } else {
                cr.set_source_rgba (0.5, 0.5, 0.5, 0.15);
            }

            double radius = cell_size * 0.25;
            double degrees = Math.PI / 180.0;
            cr.new_sub_path ();
            cr.arc (x + cell_size - radius, y + radius, radius, -90 * degrees, 0 * degrees);
            cr.arc (x + cell_size - radius, y + cell_size - radius, radius, 0 * degrees, 90 * degrees);
            cr.arc (x + radius, y + cell_size - radius, radius, 90 * degrees, 180 * degrees);
            cr.arc (x + radius, y + radius, radius, 180 * degrees, 270 * degrees);
            cr.close_path ();
            cr.fill ();

            if (is_period && is_ovulation) {
                cr.set_source_rgb (0.56, 0.25, 0.67);
                double dot_radius = cell_size * 0.2;
                cr.arc (x + cell_size / 2.0, y + cell_size / 2.0, dot_radius, 0, 2 * Math.PI);
                cr.fill ();
            }
        }
    }

    private void update_pregnancy_view () {
        var preg = db.get_active_pregnancy ();

        if (preg == null) {
            preg_empty_page.visible = true;
            preg_active_box.visible = false;
        } else {
            preg_empty_page.visible = false;
            preg_active_box.visible = true;

            var today = new GLib.DateTime.now_local ();

            var lmp = new GLib.DateTime.from_iso8601 (preg["start_date"] + "T00:00:00Z", null);
            lmp_row.subtitle = lmp.format ("%B %e, %Y");

            int total_days = preg_engine.get_gestational_day (today);
            int week = total_days / 7;
            int day = total_days % 7;
            int days_until = preg_engine.get_days_until (today);

            gestational_age_row.subtitle = _(@"$week weeks, $day days");
            trimester_row.subtitle = preg_engine.get_trimester_label (today);

            var due = new GLib.DateTime.from_iso8601 (preg["due_date"] + "T00:00:00Z", null);
            due_date_row.subtitle = due.format ("%B %e, %Y");

            if (days_until > 0) {
                days_until_due_row.subtitle = _(@"$days_until days");
            } else if (days_until == 0) {
                days_until_due_row.subtitle = _("Today!");
            } else {
                days_until_due_row.subtitle = _(@"$((-days_until)) days past due");
            }
        }

        foreach (var row in history_rows) {
            preg_history_group.remove (row);
        }
        history_rows.clear ();

        var history = db.get_pregnancy_history ();

        if (history.size == 0) {
            preg_history_group.visible = false;
        } else {
            preg_history_group.visible = true;

            foreach (var record in history) {
                var start = new GLib.DateTime.from_iso8601 (record["start_date"] + "T00:00:00Z", null);
                var end = new GLib.DateTime.from_iso8601 (record["ended_at"] + "T00:00:00Z", null);

                var diff = end.difference (start);
                int total_days = (int) (diff / TimeSpan.DAY);
                int weeks = total_days / 7;
                int days = total_days % 7;

                var row = new Adw.ActionRow () {
                    title = start.format ("%B %e, %Y"),
                    subtitle = _(@"Ended on ") + end.format ("%B %e, %Y") + _(@" ($weeks weeks, $days days)")
                };

                var del_btn = new Gtk.Button.from_icon_name ("user-trash-symbolic");
                del_btn.valign = Gtk.Align.CENTER;
                del_btn.add_css_class ("flat");
                del_btn.add_css_class ("destructive-action");
                del_btn.tooltip_text = _("Delete this record");

                string record_start_date = record["start_date"];

                del_btn.clicked.connect (() => {
                    var dialog = new Adw.AlertDialog (
                        _("Delete Pregnancy Record?"),
                        _("This will permanently remove this record from your history.")
                    );
                    dialog.add_response ("cancel", _("Cancel"));
                    dialog.add_response ("delete", _("Delete"));
                    dialog.set_response_appearance ("delete", Adw.ResponseAppearance.DESTRUCTIVE);
                    dialog.set_default_response ("cancel");
                    dialog.set_close_response ("cancel");

                    dialog.response.connect ((response) => {
                        if (response == "delete") {
                            db.delete_pregnancy_record (record_start_date);
                            update_pregnancy_view ();
                            rebuild_grid ();

                            var toast = new Adw.Toast (_("Record deleted."));
                            toast_overlay.add_toast (toast);
                        }
                    });
                    dialog.present (this);
                });

                row.add_suffix (del_btn);

                preg_history_group.add (row);
                history_rows.add (row);
            }
        }
    }

    private void draw_symptom_chart (Gtk.DrawingArea area, Cairo.Context cr, int width, int height) {
        var logs = db.get_all_symptom_logs ();

        if (logs.size == 0) {
            cr.set_source_rgba (0.5, 0.5, 0.5, 0.06);
            cr.rectangle (0, 0, width, height);
            cr.fill ();
            symptom_empty_label.visible = true;
            return;
        }
        symptom_empty_label.visible = false;

        var data = engine.get_symptom_by_cycle_day ();
        if (data.size == 0) return;

        string[] symptoms = { "cramps", "bloating", "tenderness", "fatigue",
                              "headache", "mood", "cravings" };
        string[] labels = { _("Cramps"), _("Bloating"), _("Tenderness"), _("Fatigue"),
                            _("Headache"), _("Mood"), _("Cravings") };

        int median_cycle = engine.get_median_cycle_length ();
        int days = int.max (21, int.min (median_cycle, 45));
        double label_width = 72.0;
        double right_pad = 4.0;
        double top_pad = 38.0;
        double bottom_pad = 8.0;

        double chart_w = width - label_width - right_pad;
        double cell_w = chart_w / days;
        double row_h = (height - top_pad - bottom_pad) / symptoms.length;
        double bar_h = row_h * 0.65;
        double bar_y_pad = (row_h - bar_h) / 2.0;

        cr.set_source_rgba (0.5, 0.5, 0.5, 0.65);
        cr.select_font_face ("Sans", Cairo.FontSlant.NORMAL, Cairo.FontWeight.NORMAL);
        cr.set_font_size (10);
        int[] ticks = { 1, days / 6 + 1, days / 3 + 1, days / 2 + 1, (days * 2) / 3 + 1, days };
        foreach (var t in ticks) {
            double cell_center = label_width + (t - 1) * cell_w + cell_w / 2.0;
            string s = t.to_string ();
            Cairo.TextExtents ext;
            cr.text_extents (s, out ext);
            cr.move_to (cell_center - ext.width / 2.0, 12.0);
            cr.show_text (s);
        }

        int period_len = int.min (engine.get_median_period_length (), days);
        int cycle_len = int.min (engine.get_median_cycle_length (), days);

        int luteal_len = engine.get_luteal_phase_length ();
        if (luteal_len <= 0) luteal_len = 14;

        var starts = engine.get_cycle_start_dates ();
        var opk_dates = db.get_all_positive_opk_dates ();
        int ovulation_day = 0;

        bool used_opk = false;
        if (starts.size > 0 && opk_dates.size > 0) {
            var last_start = starts.last ();
            for (int i = opk_dates.size - 1; i >= 0; i--) {
                var opk_dt = new GLib.DateTime.from_iso8601 (opk_dates[i] + "T00:00:00Z", null);
                if (opk_dt.compare (last_start) >= 0) {
                    var diff = opk_dt.difference (last_start);
                    int opk_cycle_day = (int) (diff / TimeSpan.DAY) + 1;
                    ovulation_day = opk_cycle_day + 1;
                    used_opk = true;
                    break;
                }
            }
        }

        if (!used_opk) {
            ovulation_day = cycle_len - luteal_len;
        }

        ovulation_day = int.max (period_len + 1, int.min (ovulation_day, days - 1));

        int[] phase_starts = { 0, period_len, ovulation_day - 1, ovulation_day + 1 };
        int[] phase_ends   = { period_len, ovulation_day - 1, ovulation_day + 1, days };

        string[] phase_labels = { _("M"), _("F"), _("O"), _("L") };
        double[] phase_colors = {
            0.88, 0.11, 0.14, 0.45, // Menstrual - red
            0.20, 0.82, 0.48, 0.35, // Follicular - green
            0.56, 0.25, 0.67, 0.55, // Ovulation - purple
            0.95, 0.76, 0.07, 0.45, // Luteal - gold
        };

        double bar_y = 18.0;
        double bar_height = 14.0;
        cr.set_font_size (9);
        for (int i = 0; i < phase_starts.length; i++) {
            int start = int.max (0, phase_starts[i]);
            int end = int.min (days, phase_ends[i]);
            if (end <= start) continue;

            double x0 = label_width + start * cell_w;
            double w = (end - start) * cell_w;

            int ci = i * 4;
            double cr_r = phase_colors[ci];
            double cr_g = phase_colors[ci + 1];
            double cr_b = phase_colors[ci + 2];
            double cr_a = phase_colors[ci + 3];

            double r = bar_height / 2.0;
            cr.set_source_rgba (cr_r, cr_g, cr_b, cr_a);
            draw_rounded_rect (cr, x0 + 1.0, bar_y, w - 2.0, bar_height, r);
            cr.fill ();

            cr.set_source_rgba (0.5, 0.5, 0.5, 0.9);
            Cairo.TextExtents ext;
            cr.text_extents (phase_labels[i], out ext);
            cr.move_to (x0 + w / 2.0 - ext.width / 2.0, bar_y + bar_height - 3.0);
            cr.show_text (phase_labels[i]);
        }

        int fertile_start = int.max (0, ovulation_day - 2);
        cr.set_source_rgba (0.56, 0.25, 0.67, 0.06);
        cr.rectangle (
            label_width + fertile_start * cell_w,
            top_pad,
            cell_w * 3,
            height - top_pad - bottom_pad
        );
        cr.fill ();

        cr.set_source_rgba (0.88, 0.11, 0.14, 0.06);
        cr.rectangle (label_width, top_pad, cell_w * 5, height - top_pad - bottom_pad);
        cr.fill ();

        for (int row = 0; row < symptoms.length; row++) {
            string sym = symptoms[row];
            var arr = data[sym];
            double y = top_pad + row * row_h + bar_y_pad;

            cr.set_source_rgb (0.5, 0.5, 0.5);
            cr.select_font_face ("Sans", Cairo.FontSlant.NORMAL, Cairo.FontWeight.NORMAL);
            cr.set_font_size (11);
            cr.move_to (0, y + bar_h * 0.75);
            cr.show_text (labels[row]);

            for (int d = 0; d < days; d++) {
                double x = label_width + d * cell_w;
                double? boxed_prob = arr[d];
                double prob = boxed_prob ?? 0.0;
                double gap = 1.0;
                double w = cell_w - gap;

                if (prob <= 0.001) {
                    cr.set_source_rgba (0.5, 0.5, 0.5, 0.12);
                } else {
                    double alpha = 0.3 + prob * 0.7;
                    cr.set_source_rgba (0.88, 0.11, 0.14, alpha);
                }

                double r = double.min (w, bar_h) * 0.2;
                draw_rounded_rect (cr, x, y, w, bar_h, r);
                cr.fill ();
            }
        }

        cr.set_source_rgba (0.5, 0.5, 0.5, 0.25);
        cr.set_line_width (1.0);
        cr.move_to (label_width, height - bottom_pad);
        cr.line_to (width - right_pad, height - bottom_pad);
        cr.stroke ();
    }

    private void draw_rounded_rect (Cairo.Context cr, double x, double y, double w, double h, double r) {
        double deg = Math.PI / 180.0;
        cr.new_sub_path ();
        cr.arc (x + w - r, y + r, r, -90 * deg, 0 * deg);
        cr.arc (x + w - r, y + h - r, r, 0 * deg, 90 * deg);
        cr.arc (x + r, y + h - r, r, 90 * deg, 180 * deg);
        cr.arc (x + r, y + r, r, 180 * deg, 270 * deg);
        cr.close_path ();
    }
}
