import argparse
import re
from pathlib import Path
from PIL import Image


def main():
    parser = argparse.ArgumentParser(
        description="Convert an image to a 384px wide 1-bit halftone bitmap, binary, and C header."
    )
    parser.add_argument("input_file", help="Path to the input JPG/image file")
    parser.add_argument(
        "-w", "--width", type=int, default=384,
        help="Target width in pixels (must be a multiple of 8, default: 384)"
    )
    args = parser.parse_args()

    input_path = Path(args.input_file)
    if not input_path.is_file():
        parser.error(f"File not found: {input_path}")

    if args.width % 8 != 0:
        parser.error("Width must be a multiple of 8.")

    # Sanitize filename stem into a valid C identifier
    stem = input_path.stem
    c_name = re.sub(r"\W+", "_", stem).strip("_")
    if not c_name or c_name[0].isdigit():
        c_name = f"img_{c_name}"

    img = Image.open(input_path).convert("L")

    # Resize proportionally to target width
    target_width = args.width
    target_height = int(img.height * (target_width / img.width))
    img = img.resize((target_width, target_height), Image.Resampling.LANCZOS)

    # Convert to 1-bit halftone using Floyd-Steinberg dithering
    halftone = img.convert("1")

    png_out = input_path.with_name(f"{stem}_{target_width}.png")
    bin_out = input_path.with_name(f"{stem}_{target_width}.bin")
    hdr_out = input_path.with_name(f"{stem}_{target_width}.h")

    halftone.save(png_out)

    # Export raw 1-bit bitmap bytes for Adafruit_Thermal (1 = black, 0 = white)
    raw_bytes = bytes(b ^ 0xFF for b in halftone.tobytes())
    bin_out.write_bytes(raw_bytes)

    # Generate C header file for Arduino / ESP32
    guard = f"{c_name.upper()}_{target_width}_H"
    array_name = f"{c_name}_bitmap"

    header_lines = [
        f"#ifndef {guard}",
        f"#define {guard}",
        "",
        "#include <Arduino.h>",
        "",
        f"#define {array_name.upper()}_WIDTH  {target_width}",
        f"#define {array_name.upper()}_HEIGHT {target_height}",
        "",
        f"const uint8_t PROGMEM {array_name}[] = {{"
    ]

    for i in range(0, len(raw_bytes), 12):
        chunk = raw_bytes[i:i + 12]
        hex_vals = ", ".join(f"0x{b:02X}" for b in chunk)
        comma = "," if (i + 12) < len(raw_bytes) else ""
        header_lines.append(f"  {hex_vals}{comma}")

    header_lines.extend([
        "};",
        "",
        f"#endif // {guard}",
        ""
    ])

    header_content = "\n".join(header_lines)
    hdr_out.write_text(header_content, encoding="utf-8")

    # Print header file to stdout
    print(header_content)


if __name__ == "__main__":
    main()