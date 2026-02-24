#!/usr/bin/env python3
import os
import sys
import argparse

# The channels we want to extract to map to the 14-channel Boreal CSP Filter
# (roughly mirroring Emotiv's 10-20 system format).
# The UCI dataset has 64 channels. We will pick these 14 or their closest equivalents:
TARGET_CHANNELS = [
    "AF3",
    "F7",
    "F3",
    "FC5",
    "T7",
    "P7",
    "O1",
    "O2",
    "P8",
    "T8",
    "FC6",
    "F4",
    "F8",
    "AF4",
]

# Note: The UCI dataset channels list usually includes:
# FP1, FP2, F7, F8, AF1, AF2, FZ, F4, F3, FC6, FC5, FC2, FC1, T8, T7, CZ, C3, C4, CP5, CP6, CP1, CP2, P3, P4, PZ, P8, P7, PO2, PO1, O2, O1, X, AF7, AF8, F5, F6, FT7, FT8, FC3, FC4, C5, C6, TP7, TP8, CP3, CP4, P5, P6, PO7, PO8, FT9, FT10, TPP9, TPP10, PO9, PO10, O9, O10, ND...
# We map closest names here if a direct match isn't present in UCI:
CHANNEL_MAPPING = {
    "AF3": "AF1",  # Alternative if AF3 is missing
    "AF4": "AF2",  # Alternative if AF4 is missing
}


def to_hex_16bit(val):
    """Convert float value (microvolts) to a 16-bit signed integer hex string."""
    # Scale up slightly to convert to a reasonable integer representation.
    # We might multiply microvolts by a factor of 100 or 1000 so that 5.432uV becomes 5432.
    # However, given saturation checks in hardware (-32768 to 32767), let's scale by 500 for a start.
    scaled_val = int(val * 500.0)

    # Clamp to signed 16-bit
    if scaled_val > 32767:
        scaled_val = 32767
    elif scaled_val < -32768:
        scaled_val = -32768

    # Get 16-bit hex (two's complement)
    hex_str = format(scaled_val & 0xFFFF, "04x")
    return hex_str


def main():
    parser = argparse.ArgumentParser(
        description="Convert UCI EEG dataset .rd file to Verilog .mem format."
    )
    parser.add_argument(
        "input_file", help="Path to the input .rd file (must be already uncompressed)."
    )
    parser.add_argument("output_file", help="Path to output .mem file.")
    args = parser.parse_args()

    if not os.path.isfile(args.input_file):
        print(f"Error: Could not find '{args.input_file}'", file=sys.stderr)
        sys.exit(1)

    # Initialize a buffer for our 14 channels per time sample
    # Structure: time_samples[sample_index][channel_name] = voltage_value
    time_samples = {}

    # We will build a list of actual channels found that map to our target set
    found_channels = set()
    mapped_target_names = {}
    for target in TARGET_CHANNELS:
        mapped_target_names[target] = target

    import gzip

    open_func = gzip.open if args.input_file.endswith(".gz") else open
    mode = "rt" if args.input_file.endswith(".gz") else "r"

    with open_func(args.input_file, mode) as f:
        for line in f:
            if line.startswith("#"):
                continue

            parts = line.strip().split()
            if len(parts) != 4:
                continue

            # format: trial_index channel_name sample_index voltage
            # e.g.: 0 FP1 0 3.082
            trial_idx, chan_name, sample_idx, voltage = parts
            sample_idx = int(sample_idx)
            voltage = float(voltage)

            chan_name = chan_name.upper()

            # Find matching target
            matched_target = None
            if chan_name in TARGET_CHANNELS:
                matched_target = chan_name
            elif chan_name in CHANNEL_MAPPING.values():
                for t, v in CHANNEL_MAPPING.items():
                    if v == chan_name:
                        matched_target = t
                        break

            if matched_target:
                found_channels.add(matched_target)
                if sample_idx not in time_samples:
                    time_samples[sample_idx] = {}
                time_samples[sample_idx][matched_target] = voltage

    print(
        f"Found {len(found_channels)} out of 14 target channels in {args.input_file}."
    )
    print("Channels found:", found_channels)

    # Warn if missing any
    missing = set(TARGET_CHANNELS) - found_channels
    if missing:
        print(
            f"WARNING: The following target channels were missing and will report 0: {missing}"
        )

    # Write out hex data
    max_sample = max(time_samples.keys()) if time_samples else -1
    out_lines = 0
    with open(args.output_file, "w") as out_f:
        out_f.write("// UCI EEG Data Memory File\n")
        out_f.write(
            "// Format: 14 Hex values per line (AF3, F7, F3, FC5, T7, P7, O1, O2, P8, T8, FC6, F4, F8, AF4)\n"
        )

        for s in range(max_sample + 1):
            if s not in time_samples:
                continue

            row_hex_strs = []
            for target in TARGET_CHANNELS:
                val = time_samples[s].get(target, 0.0)
                row_hex_strs.append(to_hex_16bit(val))

            out_f.write(" ".join(row_hex_strs) + "\n")
            out_lines += 1

    print(f"Successfully wrote {out_lines} samples to {args.output_file}")


if __name__ == "__main__":
    main()
