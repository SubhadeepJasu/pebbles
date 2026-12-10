// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Subhadeep Jasu <subhadeep107@proton.me>

namespace Pebbles {
    [GtkTemplate (ui = "/com/github/subhadeepjasu/pebbles/ui/calculus_display.ui")]
    public class CalculusDisplay : Display {
        private Pebbles.Settings settings;
        private bool _shift_on;
        public bool shift_on {
            get {
                return _shift_on;
            } set {
                _shift_on = value;
                shift_label.opacity = value ? 1 : 0.2;
            }
        }
        public bool integral_mode { get; set; }
        public double limit_a;
        public double limit_b;
        public double limit_x;

        [GtkChild]
        private unowned Gtk.Label deg_label;
        [GtkChild]
        private unowned Gtk.Label rad_label;
        [GtkChild]
        private unowned Gtk.Label grad_label;
        [GtkChild]
        private unowned Gtk.Label shift_label;
        [GtkChild]
        private unowned Gtk.Label memory_label;
        [GtkChild]
        private unowned Gtk.Label global_memory_label;
        [GtkChild]
        private unowned Gtk.Label main_label;
        [GtkChild]
        public unowned Gtk.Entry main_entry;
        [GtkChild]
        private unowned Gtk.Entry limit_entry_a;
        [GtkChild]
        private unowned Gtk.Entry limit_entry_b;
        [GtkChild]
        private unowned Gtk.Entry limit_entry_der;
        [GtkChild]
        public unowned HistoryDisplay history_display;

        private Gtk.GestureClick right_click_gesture;
        private Gtk.EventControllerFocus focus_controller_main;
        private Gtk.EventControllerFocus focus_controller_a;
        private Gtk.EventControllerFocus focus_controller_b;
        private Gtk.EventControllerFocus focus_controller_der;
        private EntryFormatter entry_formatter;
        private unowned Gtk.Entry focused_entry;

        construct {
            entry_formatter = new EntryFormatter (main_entry);
            focused_entry = main_entry;

            settings = Pebbles.Settings.get_default ();
            settings.changed["global-angle-unit"].connect ((key) => {
                set_angle_unit (settings.global_angle_unit);
            });

            realize.connect_after (() => {
                var window = (MainWindow) get_ancestor (typeof (MainWindow));
                window.on_key_down.connect ((mode) => {
                    if (mode == Pebbles.Context.CALCULUS && focused_entry != null && !focused_entry.has_focus) {
                        focused_entry.grab_focus_without_selecting ();
                    }
                });

                window.on_all_clear.connect ((ctx) => {
                    if (ctx == context) {
                        all_clear ();
                    }
                });
            });

            set_angle_unit (settings.global_angle_unit);
            main_entry.text = settings.last_input_calculus.replace (".", get_local_radix_symbol ());
            main_label.label = format_number_string (settings.last_output_calculus);

            right_click_gesture = new Gtk.GestureClick ();
            right_click_gesture.set_button (Gdk.BUTTON_SECONDARY);
            right_click_gesture.pressed.connect (() => {

            });

            if (settings.load_last_session) {
                limit_entry_a.text = format_number_string (settings.last_input_calculus_lower_lim);
                limit_entry_b.text = format_number_string (settings.last_input_calculus_upper_lim);
                limit_entry_der.text = format_number_string (settings.last_input_calculus_x);
            }

            focus_controller_main = new Gtk.EventControllerFocus ();
            focus_controller_main.enter.connect (() => {
                focused_entry = main_entry;
            });
            main_entry.add_controller (focus_controller_main);

            focus_controller_der = new Gtk.EventControllerFocus ();
            focus_controller_der.enter.connect (() => {
                focused_entry = limit_entry_der;
            });
            limit_entry_der.add_controller (focus_controller_der);

            focus_controller_a = new Gtk.EventControllerFocus ();
            focus_controller_a.enter.connect (() => {
                focused_entry = limit_entry_a;
            });
            limit_entry_a.add_controller (focus_controller_a);

            focus_controller_b = new Gtk.EventControllerFocus ();
            focus_controller_b.enter.connect (() => {
                focused_entry = limit_entry_b;
            });
            limit_entry_b.add_controller (focus_controller_b);
        }

        public void write (string str) {
            int position = focused_entry.get_position ();
            focused_entry.do_insert_text (str, -1, ref position);
            focused_entry.set_position (position);
        }

        [GtkCallback]
        public void set_limit_a (Gtk.Editable entry) {
            var _text = clean_number_string (entry.text);
            limit_a = double.parse (_text);
            settings.last_input_calculus_lower_lim = _text;
        }

        [GtkCallback]
        public void set_limit_b (Gtk.Editable entry) {
            var _text = clean_number_string (entry.text);
            limit_b = double.parse (_text);
            settings.last_input_calculus_upper_lim = _text;
        }

        [GtkCallback]
        public void set_limit_x (Gtk.Editable entry) {
            var _text = clean_number_string (entry.text);
            limit_x = double.parse (_text);
            settings.last_input_calculus_x = _text;
        }

        [GtkCallback]
        public void input () {
            on_input (main_entry.text.replace (get_local_separator_symbol (), ""));
            settings.last_input_calculus = clean_number_string (main_entry.text);
        }

        [GtkCallback]
        protected void insert_from_history (string? text) {
            write (text.replace (".", get_local_radix_symbol ()));
        }

        [GtkCallback]
        protected void recall_history (HistoryModel data) {
            main_entry.set_text (data.input.replace (".", get_local_radix_symbol ()));
            main_entry.set_position ((int) main_entry.text_length);
            main_label.set_text (format_number_string (data.result));
            if (data.metadata.metadata_2 == 1) {
                limit_entry_a.text = data.metadata.metadata_3.replace (".", get_local_radix_symbol ());
                limit_entry_b.text = data.metadata.metadata_4.replace (".", get_local_radix_symbol ());
            } else {
                limit_entry_der.text = data.metadata.metadata_3.replace (".", get_local_radix_symbol ());
            }
        }

        public void show_result (string result) {
            if (result != "E") {
                add_css_class ("fade");
                Timeout.add (100, () => {
                    main_label.label = format_number_string (result);
                    remove_css_class ("fade");
                    settings.last_output_calculus = clean_number_string (main_label.label);
                    return false;
                });
            } else {
                main_label.set_text (_("Error"));
                add_css_class ("shake");
                Timeout.add_once (400, () => {
                    remove_css_class ("shake");
                    focused_entry.grab_focus_without_selecting ();
                });
            }
        }

        public void set_angle_unit (GlobalAngleUnit unit) {
            switch (unit) {
                case DEG:
                    deg_label.opacity = 1;
                    rad_label.opacity = 0.2;
                    grad_label.opacity = 0.2;
                    break;
                case RAD:
                    deg_label.opacity = 0.2;
                    rad_label.opacity = 1;
                    grad_label.opacity = 0.2;
                    break;
                case GRAD:
                    deg_label.opacity = 0.2;
                    rad_label.opacity = 0.2;
                    grad_label.opacity = 1;
                    break;
            }
        }

        public void all_clear () {
            show_result ("0");
            main_entry.text = "0";
            main_entry.set_position (1);

            limit_entry_a.text = "";
            limit_entry_b.text = "";
            limit_entry_der.text = "";
        }

        public void backspace () {
            int start, end;
            focused_entry.get_selection_bounds (out start, out end);

            if (start == end) {
                int pos = focused_entry.get_position ();
                if (pos > 0) {
                    focused_entry.delete_text (pos - 1, pos);
                    focused_entry.set_position (pos - 1);
                }
            } else {
                focused_entry.delete_text (start, end);
                focused_entry.set_position (start);
            }
        }

        public void set_memory_present (bool present) {
            memory_label.opacity = present ? 1 : 0.2;
        }

        public void set_global_memory_present (bool present) {
            global_memory_label.opacity = present ? 1 : 0.2;
        }

        public void show_history (HistoryModel[] history) {
            history_display.update_list (history);
        }

        public override void copy () {
            get_clipboard ().set_text (main_label.label.replace (get_local_separator_symbol (), ""));
        }
    }
}
