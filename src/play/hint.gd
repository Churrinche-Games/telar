class_name Hint
extends RefCounted
## The next thing a person could work out, or the marks that are wrong.

## The cells it's about, what they become (PlayState.NONE for wrong marks) and the line it looks at
## (axis -1: none).
var cells := PackedInt32Array()
var marks := PackedByteArray()
var axis := -1
var index := -1
## The text's key; `number` fills it when it has a %d.
var text_key: String
var number := 0
