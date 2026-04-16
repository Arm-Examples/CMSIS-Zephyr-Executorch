/*
 * ExecuTorch model placement for Corstone-320.
 *
 * Place the embedded model blob (network_model_sec) in DDR to avoid
 * overflowing SRAM when using larger models.
 */

SECTION_DATA_PROLOGUE(network_model_sec,,SUBALIGN(16))
{
	. = ALIGN(16);
	*(network_model_sec)
} GROUP_LINK_IN(ROMABLE_REGION)
