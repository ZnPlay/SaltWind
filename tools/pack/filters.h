// Lossless resource filters for the SaltWind Godot 4.8 player.
// Shared by the release templates and the build-time byte comparison.
#pragma once

#include <cstdint>
#include <cstring>

namespace saltwind {

constexpr uint32_t FORMAT = 0x31435753; // "SWC1" in little endian.
constexpr uint32_t MAX_BYTES = 32 * 1024 * 1024;
constexpr uint32_t MAX_SPANS = 1024;

inline uint32_t word(const uint8_t *p) {
	uint32_t result;
	std::memcpy(&result, p, sizeof(result));
	return result;
}

inline uint16_t half(const uint8_t *p) {
	uint16_t result;
	std::memcpy(&result, p, sizeof(result));
	return result;
}

inline uint16_t unzig(uint16_t x) {
	return (x >> 1) ^ -(x & 1);
}

inline void store(uint8_t *out, uint16_t x) {
	std::memcpy(out, &x, sizeof(x));
}

// Re-interleave the byte planes and integrate the modular 16-bit differences.
// The input may be unaligned inside a Godot Variant.
inline void records(const uint8_t *src, uint8_t *dst, uint32_t size, uint32_t stride, bool pcm) {
	const uint32_t rows = size / stride;
	for (uint32_t col = 0; col < stride; col += 2) {
		const uint8_t *lo = src + col * rows;
		const uint8_t *hi = lo + rows;
		uint16_t value = 0;
		uint16_t delta = 0;
		for (uint32_t row = 0; row < rows; ++row) {
			const uint16_t diff = unzig(lo[row] | (hi[row] << 8));
			delta = pcm ? delta + diff : diff;
			value += delta;
			store(dst + row * stride + col, value);
		}
	}
}

// Reconstruct the exact half-float bits, including negative channel differences.
// The median edge predictor only needs the previous row of each channel.
inline void lighting(const uint8_t *src, uint8_t *dst) {
	constexpr uint32_t width = 2048;
	constexpr uint32_t plane = width * width;
	for (uint32_t c = 0; c < 3; ++c) {
		uint16_t previous[width] = {};
		const uint8_t *lo = src + c * 2 * plane;
		const uint8_t *hi = lo + plane;
		for (uint32_t y = 0; y < width; ++y) {
			uint16_t left = 0;
			uint16_t corner = 0;
			for (uint32_t x = 0; x < width; ++x) {
				const uint32_t i = y * width + x;
				const uint16_t up = previous[x];
				uint16_t value = unzig(lo[i] | (hi[i] << 8));
				if (x && y) {
					const uint16_t low = left < up ? left : up;
					const uint16_t high = left > up ? left : up;
					value += corner >= high ? low : (corner <= low ? high : left + up - corner);
				}
				corner = up;
				left = previous[x] = value;
				store(dst + 6 * i + c * 2, value);
			}
		}
	}
	for (uint32_t i = 0; i < plane; ++i, dst += 6) {
		const uint16_t green = half(dst + 2);
		store(dst, half(dst) + green);
		store(dst + 4, half(dst + 4) + green);
	}
}

inline bool restore_span(uint32_t kind, const uint8_t *src, uint8_t *dst, uint32_t size) {
	if (kind == 1 && size == 2048 * 2048 * 6) {
		lighting(src, dst);
	} else if (kind == 2 && size % 4 == 0) { // RGBA8, all mip levels.
		for (uint32_t c = 0; c < 4; ++c) {
			uint8_t v = 0;
			for (uint32_t i = c; i < size; i += 4) {
				v += *src++;
				dst[i] = v;
			}
		}
	} else if (kind == 3 && size % 8 == 0) { // BC1 endpoints and verbatim selectors.
		for (uint32_t i = 0; i < size / 8; ++i) {
			const uint16_t first = half(src + 2 * i);
			const uint16_t delta = half(src + size / 4 + 2 * i);
			store(dst + 8 * i, first);
			store(dst + 8 * i + 2, first + delta);
			std::memcpy(dst + 8 * i + 4, src + size / 2 + 4 * i, 4);
		}
	} else if (kind == 4 && size % 2 == 0) {
		records(src, dst, size, 2, true);
	} else if (kind >= 18 && kind <= 36 && kind % 2 == 0 && size % (kind - 16) == 0) {
		records(src, dst, size, kind - 16, false);
	} else {
		return false;
	}
	return true;
}

// The Zstandard frame contains a count, sorted (kind, offset, length)
// descriptors, then exactly the original number of bytes.
inline bool restore(const uint8_t *frame, uint32_t length, uint8_t *dst, uint32_t size) {
	if (length < 4 || size == 0 || size > MAX_BYTES) {
		return false;
	}
	const uint32_t count = word(frame);
	if (count > MAX_SPANS || length != 4 + 12 * count + size) {
		return false;
	}
	const uint8_t *src = frame + 4 + 12 * count;
	uint32_t pos = 0;
	for (uint32_t i = 0; i < count; ++i) {
		const uint8_t *desc = frame + 4 + 12 * i;
		const uint32_t kind = word(desc);
		const uint32_t offset = word(desc + 4);
		const uint32_t bytes = word(desc + 8);
		if (!bytes || offset < pos || offset > size || bytes > size - offset) {
			return false;
		}
		std::memcpy(dst + pos, src + pos, offset - pos);
		if (!restore_span(kind, src + offset, dst + offset, bytes)) {
			return false;
		}
		pos = offset + bytes;
	}
	std::memcpy(dst + pos, src + pos, size - pos);
	return true;
}

} // namespace saltwind
