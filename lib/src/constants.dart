/// The frame the particle system measures time in, in seconds: speeds and
/// forces are per 60th of a second, whatever the screen's refresh rate.
const double kLowLimit = 1 / 60;
const desiredSpeed = 1 / kLowLimit;

/// The longest step the particles are moved by at once, in seconds. A longer
/// frame moves them by several.
const double kMaxStep = 1 / 240;

/// The longest frame the particles catch up with, in seconds: after a longer
/// hitch they go on from where they were, rather than jumping ahead.
const double kMaxFrame = 1 / 10;
