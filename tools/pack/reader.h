// Included in the two Godot resource readers for release templates only.
#pragma once

#include "core/io/compression.h"
#include "core/io/file_access.h"
#include "filters.h"

namespace saltwind {

inline Error read_block(const Ref<FileAccess> &file, Vector<uint8_t> &output, uint32_t expected = 0) {
	const uint32_t size = file->get_32();
	const uint32_t length = file->get_32();
	const uint32_t packed = file->get_32();
	if (size == 0 || size > MAX_BYTES || (expected && size != expected) ||
			length < size + 4 || length > size + 4 + 12 * MAX_SPANS ||
			packed == 0 || packed > MAX_BYTES || file->get_position() + packed > file->get_length()) {
		return ERR_FILE_CORRUPT;
	}

	Vector<uint8_t> frame;
	{
		const Vector<uint8_t> bytes = file->get_buffer(packed);
		if (bytes.size() != packed || frame.resize(length) != OK ||
				Compression::decompress(frame.ptrw(), length, bytes.ptr(), packed, Compression::MODE_ZSTD) != length) {
			return ERR_FILE_CORRUPT;
		}
	}
	if (output.resize(size) != OK) {
		return ERR_OUT_OF_MEMORY;
	}
	return restore(frame.ptr(), length, output.ptrw(), size) ? OK : ERR_FILE_CORRUPT;
}

} // namespace saltwind
