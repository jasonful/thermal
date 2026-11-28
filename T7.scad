// ============================================================================
// T7-A1X Thermal Printer + Seeed XIAO ESP32-C3 Enclosure
// ============================================================================

// Select what to render: "assembly", "shell", or "lid"
part = "lid";

// Optional rear DC barrel jack hole (8.2 mm) for dedicated 5-9V printer power
include_dc_jack = true;

// --- T7-A1X Printer Dimensions (mm) ---
cutout_w     = 73.5;   // Spec installation width
cutout_h     = 74.0;   // Spec installation height
printer_d    = 35.34;  // Depth behind bezel

// --- Seeed XIAO ESP32-C3 Dimensions (mm) ---
xiao_w       = 17.5;
xiao_l       = 21.0;
xiao_tol     = 0.4;    // Print clearance around PCB
xiao_pcb_t   = 1.6;
xiao_standoff= 2.0;    // Clearance under PCB for solder joints
usb_center_z = xiao_standoff + xiao_pcb_t + 1.6; // ~5.2 mm above lid top

// --- Enclosure Parameters (mm) ---
wall         = 2.8;
top_thick    = 2.5;    // 2.5 mm allows printer snap-clips to engage
lid_thick    = 2.5;
corner_r     = 4.0;

inner_w      = 90.0;   // Clears 73.5 mm cutout + 4 corner screw bosses
inner_l      = 104.0;  // 74 mm printer + ~27 mm rear electronics bay
inner_h      = 43.0;   // Clears 35.34 mm printer depth + wire routing

outer_w      = inner_w + 2 * wall;
outer_l      = inner_l + 2 * wall;
shell_h      = inner_h + top_thick;

// Printer cutout position (shifted toward front; electronics bay at rear y=0)
cutout_x     = (outer_w - cutout_w) / 2;
cutout_y     = outer_l - wall - 3.0 - cutout_h;

// Corner M3 screw boss positions
boss_offset  = wall + 3.8;
boss_r       = 3.6;
screw_hole_r = 1.45;   // Tap directly for M3 (or use 2.05 for M3 heat-set)

$fn = 48;

// ============================================================================
// Render Selection
// ============================================================================
if (part == "assembly") {
    color("SlateGray", 0.85)
        translate([0, 0, lid_thick])
            main_shell();
    color("DimGray")
        bottom_lid();
} else if (part == "shell") {
    // Oriented upside-down (top face on print bed) for support-free printing
    translate([0, outer_l, shell_h])
        rotate([180, 0, 0])
            main_shell();
} else if (part == "lid") {
    // Printed flat on the bed
    bottom_lid();
}

// ============================================================================
// Modules
// ============================================================================
module rounded_rect(w, l, h, r) {
    hull() {
        for (x = [r, w - r])
            for (y = [r, l - r])
                translate([x, y, 0])
                    cylinder(h = h, r = r);
    }
}

module boss_positions() {
    for (x = [boss_offset, outer_w - boss_offset])
        for (y = [boss_offset, outer_l - boss_offset])
            translate([x, y, 0])
                children();
}

module main_shell() {
    difference() {
        union() {
            // Outer body
            difference() {
                rounded_rect(outer_w, outer_l, shell_h, corner_r);
                translate([wall, wall, -0.1])
                    rounded_rect(inner_w, inner_l, inner_h + 0.1, max(1, corner_r - wall));
            }
            // Internal M3 screw bosses
            boss_positions()
                cylinder(h = inner_h, r = boss_r);
        }

        // 1. T7-A1X Top Panel Cutout
        translate([cutout_x, cutout_y, inner_h - 0.5])
            cube([cutout_w, cutout_h, top_thick + 1.0]);

        // 2. M3 Screw Holes in Bosses (14 mm deep from bottom edge)
        boss_positions()
            translate([0, 0, -0.1])
                cylinder(h = 14.0, r = screw_hole_r);

        // 3. Exposed USB-C Port Cutout (Rear Wall, centered in X)
        // Main through-hole (11.0 x 5.5 mm)
        translate([outer_w / 2, -0.1, usb_center_z])
            rotate([-90, 0, 0])
                hull() {
                    translate([-2.75, 0, 0]) cylinder(h = wall + 0.5, d = 5.5);
                    translate([ 2.75, 0, 0]) cylinder(h = wall + 0.5, d = 5.5);
                }

        // Outer recess for thick USB-C cable overmolds (14.0 x 8.5 x 1.0 mm)
        translate([outer_w / 2, -0.1, usb_center_z])
            rotate([-90, 0, 0])
                hull() {
                    translate([-2.75, 0, 0]) cylinder(h = 1.1, d = 8.5);
                    translate([ 2.75, 0, 0]) cylinder(h = 1.1, d = 8.5);
                }

        // 4. Optional DC Barrel Jack Hole (Rear Wall, left of USB-C)
        if (include_dc_jack) {
            translate([24.0, -0.1, 14.0])
                rotate([-90, 0, 0])
                    cylinder(h = wall + 0.5, d = 8.2);
        }
    }
}

module bottom_lid() {
    pocket_w = xiao_w + xiao_tol;
    pocket_l = xiao_l + xiao_tol;
    cradle_wall = 2.2;
    cradle_h = xiao_standoff + xiao_pcb_t + 1.5;

    difference() {
        union() {
            // Base plate
            rounded_rect(outer_w, outer_l, lid_thick, corner_r);

            // Inner alignment lip (inset 0.3 mm for easy fit)
            translate([wall + 0.3, wall + 0.3, lid_thick])
                difference() {
                    rounded_rect(inner_w - 0.6, inner_l - 0.6, 1.5, max(1, corner_r - wall));
                    translate([1.8, 1.8, -0.1])
                        rounded_rect(inner_w - 4.2, inner_l - 4.2, 1.8, 1.0);
                }

            // Seeed XIAO ESP32-C3 Cradle (aligned to rear wall USB-C cutout)
            translate([outer_w / 2, wall + 0.5, lid_thick]) {
                // Left & Right side walls + bottom rail ledges
                for (side = [-1, 1]) {
                    // Outer retaining wall
                    translate([side * (pocket_w / 2 + cradle_wall / 2) - cradle_wall / 2, 0, 0])
                        cube([cradle_wall, pocket_l + cradle_wall, cradle_h]);
                    // Standoff ledge under PCB edges
                    translate([side * (pocket_w / 2 - 1.2) - 1.2, 0, 0])
                        cube([2.4, pocket_l, xiao_standoff]);
                }
                // Solid rear backstop (absorbs USB-C plug insertion force)
                translate([-(pocket_w / 2 + cradle_wall), pocket_l, 0])
                    cube([pocket_w + 2 * cradle_wall, cradle_wall, cradle_h]);
            }
        }

        // Countersunk M3 mounting holes (through-holes)
        boss_positions() {
            translate([0, 0, -0.1])
                cylinder(h = lid_thick + 2.0, r = 1.7);
            // Countersink for flathead M3 (or counterbore for socket head)
            translate([0, 0, -0.1])
                cylinder(h = 1.6, r1 = 3.2, r2 = 1.7);
        }

        // Passive ventilation slots under the printer PCB
        for (i = [-2 : 2]) {
            translate([outer_w / 2 + i * 10 - 1.5, 45, -0.1])
                cube([3.0, 26.0, lid_thick + 0.2]);
        }
    }
}
