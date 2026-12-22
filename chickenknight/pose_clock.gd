extends RefCounted

# Only sample artwork on these ticks. Physics and input run at full speed.
const FPS := 12

static func frame(seconds: float) -> int:
	return floori(seconds * FPS + 0.00001)


static func sample(seconds: float) -> float:
	return float(frame(seconds)) / FPS
