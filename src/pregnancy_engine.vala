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

    // TODO: get_gestational_week (today)

    // TODO: get_gestational_day (today)

    // TODO: get_trimester (today)

    // TODO: get_days_until (today)

    // TODO: calculate_due_date (lmp)
}
