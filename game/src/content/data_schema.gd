class_name DataSchema
extends RefCounted
## Tiny schema checker for JSON content. Returns a normalised copy (integers as
## int, defaults filled in) and appends readable messages to `errors`.


static func num(minimum: float = 0.0, maximum: float = 1.0e6) -> Dictionary:
	return {"t": "num", "min": minimum, "max": maximum}


static func integer(minimum: int = 0, maximum: int = 1000000) -> Dictionary:
	return {"t": "int", "min": minimum, "max": maximum}


static func text(allowed: Array = []) -> Dictionary:
	return {"t": "text", "in": allowed}


static func flag() -> Dictionary:
	return {"t": "flag"}


static func list(of: Dictionary, minimum: int = 0, maximum: int = 1000) -> Dictionary:
	return {"t": "list", "of": of, "min": minimum, "max": maximum}


## Object whose keys are free identifiers.
static func table(of: Dictionary) -> Dictionary:
	return {"t": "table", "of": of}


## Object with fixed fields. `optional` maps a field to [spec, default].
static func object(required: Dictionary, optional: Dictionary = {}) -> Dictionary:
	return {"t": "object", "required": required, "optional": optional}


## Object whose fields depend on the value of the text field `key`.
static func variant(key: String, variants: Dictionary) -> Dictionary:
	return {"t": "variant", "key": key, "variants": variants}


static func check(value: Variant, spec: Dictionary, path: String, errors: PackedStringArray) -> Variant:
	match spec["t"]:
		"num", "int":
			return _check_number(value, spec, path, errors)
		"text":
			if not value is String:
				return _fail(errors, path, "expected text", value)
			var allowed: Array = spec["in"]
			if not allowed.is_empty() and not allowed.has(value):
				return _fail(errors, path, "expected one of %s" % ", ".join(PackedStringArray(allowed)), value)
			return value
		"flag":
			return value if value is bool else _fail(errors, path, "expected true or false", value)
		"list":
			return _check_list(value, spec, path, errors)
		"table":
			return _check_table(value, spec, path, errors)
		"object":
			return _check_object(value, spec, path, errors)
		"variant":
			return _check_variant(value, spec, path, errors)
	return null


static func _check_number(value: Variant, spec: Dictionary, path: String, errors: PackedStringArray) -> Variant:
	var whole: bool = spec["t"] == "int"
	if not (value is int or value is float) or not is_finite(value) or (whole and value != floorf(value)):
		return _fail(errors, path, "expected a whole number" if whole else "expected a number", value)
	if value < spec["min"] or value > spec["max"]:
		return _fail(errors, path, "expected a value from %s to %s" % [spec["min"], spec["max"]], value)
	return int(value) if whole else float(value)


static func _check_list(value: Variant, spec: Dictionary, path: String, errors: PackedStringArray) -> Variant:
	if not value is Array:
		return _fail(errors, path, "expected a list", value)
	if value.size() < spec["min"] or value.size() > spec["max"]:
		errors.append("%s: expected %d to %d elements, got %d" % [path, spec["min"], spec["max"], value.size()])
		return null
	var result: Array = []
	for i: int in value.size():
		result.append(check(value[i], spec["of"], "%s[%d]" % [path, i], errors))
	return result


static func _check_table(value: Variant, spec: Dictionary, path: String, errors: PackedStringArray) -> Variant:
	if not value is Dictionary:
		return _fail(errors, path, "expected an object", value)
	var result: Dictionary = {}
	for key: String in value:
		if not key.is_valid_ascii_identifier() or key != key.to_lower():
			errors.append("%s: invalid id \"%s\", use lower_snake_case" % [path, key])
		result[key] = check(value[key], spec["of"], "%s.%s" % [path, key], errors)
	return result


static func _check_object(value: Variant, spec: Dictionary, path: String, errors: PackedStringArray) -> Variant:
	if not value is Dictionary:
		return _fail(errors, path, "expected an object", value)
	var required: Dictionary = spec["required"]
	var optional: Dictionary = spec["optional"]
	var result: Dictionary = {}
	for key: String in value:
		if not required.has(key) and not optional.has(key):
			errors.append("%s: unknown field \"%s\"" % [path, key])
	for key: String in required:
		if value.has(key):
			result[key] = check(value[key], required[key], "%s.%s" % [path, key], errors)
		else:
			errors.append("%s: missing field \"%s\"" % [path, key])
	for key: String in optional:
		if value.has(key):
			result[key] = check(value[key], optional[key][0], "%s.%s" % [path, key], errors)
		else:
			result[key] = optional[key][1]
	return result


static func _check_variant(value: Variant, spec: Dictionary, path: String, errors: PackedStringArray) -> Variant:
	if not value is Dictionary:
		return _fail(errors, path, "expected an object", value)
	var variants: Dictionary = spec["variants"]
	var kind: Variant = value.get(spec["key"])
	if not kind is String or not variants.has(kind):
		return _fail(errors, "%s.%s" % [path, spec["key"]], "expected one of %s" % ", ".join(PackedStringArray(variants.keys())), kind)
	return _check_object(value, variants[kind], path, errors)


static func _fail(errors: PackedStringArray, path: String, message: String, value: Variant) -> Variant:
	errors.append("%s: %s, got %s" % [path, message, JSON.stringify(value)])
	return null
