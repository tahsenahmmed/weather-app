//! Platform-independent weather particle simulation for Pasos.
//!
//! This crate deliberately contains simulation math only. Flutter remains
//! responsible for rendering, animation timing, and all existing UI motion.

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RainConfig {
    pub width: f32,
    pub height: f32,
    pub particle_count: usize,
    pub fall_speed: f32,
    /// Horizontal drift in logical pixels per second.
    pub wind_x: f32,
    pub seed: u64,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ParticleSnapshot {
    pub x: f32,
    pub y: f32,
    pub length: f32,
    pub opacity: f32,
}

#[derive(Clone, Copy, Debug)]
struct Particle {
    x: f32,
    y: f32,
    speed: f32,
    length: f32,
    opacity: f32,
}

/// Deterministic rain simulation. It owns no graphics or platform resources.
#[derive(Debug)]
pub struct RainSimulation {
    width: f32,
    height: f32,
    wind_x: f32,
    random_state: u64,
    particles: Vec<Particle>,
}

impl RainSimulation {
    pub fn new(config: RainConfig) -> Self {
        let width = finite_positive(config.width, 1.0);
        let height = finite_positive(config.height, 1.0);
        let base_speed = finite_positive(config.fall_speed, 1.0);
        let wind_x = if config.wind_x.is_finite() {
            config.wind_x.clamp(-500.0, 500.0)
        } else {
            0.0
        };
        let mut simulation = Self {
            width,
            height,
            wind_x,
            random_state: config.seed.max(1),
            particles: Vec::with_capacity(config.particle_count.min(4096)),
        };

        for _ in 0..config.particle_count.min(4096) {
            let x = simulation.random_unit() * width;
            let y = simulation.random_unit() * height;
            let speed = base_speed * (0.75 + simulation.random_unit() * 0.5);
            let length = 6.0 + simulation.random_unit() * 9.0;
            let opacity = 0.18 + simulation.random_unit() * 0.22;
            simulation.particles.push(Particle {
                x,
                y,
                speed,
                length,
                opacity,
            });
        }
        simulation
    }

    /// Advances the simulation by elapsed seconds.
    ///
    /// The timestep is capped to keep a delayed frame from causing particles
    /// to jump across the entire scene.
    pub fn step(&mut self, delta_seconds: f32) {
        if !delta_seconds.is_finite() || delta_seconds <= 0.0 {
            return;
        }
        let dt = delta_seconds.min(0.05);
        for index in 0..self.particles.len() {
            let recycle = {
                let particle = &mut self.particles[index];
                particle.x += self.wind_x * dt;
                particle.y += particle.speed * dt;

                if particle.x < 0.0 {
                    particle.x += self.width;
                } else if particle.x >= self.width {
                    particle.x -= self.width;
                }

                if particle.y > self.height + particle.length {
                    particle.y = -particle.length;
                    true
                } else {
                    false
                }
            };

            if recycle {
                let x = self.next_random_unit() * self.width;
                self.particles[index].x = x;
            }
        }
    }

    /// Returns a stable snapshot for a renderer to consume in one batch.
    pub fn snapshot(&self) -> Vec<ParticleSnapshot> {
        self.particles
            .iter()
            .map(|particle| ParticleSnapshot {
                x: particle.x,
                y: particle.y,
                length: particle.length,
                opacity: particle.opacity,
            })
            .collect()
    }

    fn random_unit(&mut self) -> f32 {
        self.next_random_unit()
    }

    fn next_random_unit(&mut self) -> f32 {
        // Small deterministic PRNG: no external dependency and reproducible tests.
        self.random_state = self
            .random_state
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1_442_695_040_888_963_407);
        ((self.random_state >> 40) as u32) as f32 / (u32::MAX as f32)
    }
}

fn finite_positive(value: f32, fallback: f32) -> f32 {
    if value.is_finite() && value > 0.0 {
        value
    } else {
        fallback
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn config() -> RainConfig {
        RainConfig {
            width: 320.0,
            height: 640.0,
            particle_count: 48,
            fall_speed: 220.0,
            wind_x: 24.0,
            seed: 7,
        }
    }

    #[test]
    fn same_seed_produces_same_initial_particles() {
        let first = RainSimulation::new(config());
        let second = RainSimulation::new(config());
        assert_eq!(first.snapshot(), second.snapshot());
    }

    #[test]
    fn step_moves_particles_down_and_with_wind() {
        let mut simulation = RainSimulation::new(config());
        let before = simulation.snapshot();
        simulation.step(0.01);
        let after = simulation.snapshot();

        assert!(after
            .iter()
            .zip(before.iter())
            .all(|(next, old)| { next.y > old.y && next.x > old.x }));
    }

    #[test]
    fn particles_recycle_after_leaving_the_scene() {
        let mut cfg = config();
        cfg.height = 1.0;
        cfg.fall_speed = 500.0;
        cfg.particle_count = 1;
        let mut simulation = RainSimulation::new(cfg);

        simulation.step(0.05);
        let particle = simulation.snapshot()[0];
        assert!(particle.y < 0.0);
        assert!((0.0..cfg.width).contains(&particle.x));
    }

    #[test]
    fn invalid_timestep_does_not_change_state() {
        let mut simulation = RainSimulation::new(config());
        let before = simulation.snapshot();
        simulation.step(f32::NAN);
        simulation.step(-1.0);
        simulation.step(0.0);
        assert_eq!(before, simulation.snapshot());
    }

    #[test]
    fn particle_count_is_bounded() {
        let mut cfg = config();
        cfg.particle_count = usize::MAX;
        let simulation = RainSimulation::new(cfg);
        assert_eq!(simulation.snapshot().len(), 4096);
    }
}

/// Batch-computes the precipitation streaks used by the Flutter weather painter.
///
/// Each particle is packed as x, y, length, opacity, and horizontal slant.
///
/// # Safety
/// `output` must point to a writable buffer containing at least 300 floats.
#[no_mangle]
pub unsafe extern "C" fn pasos_rain_particles(
    progress: f32,
    center_x: f32,
    center_y: f32,
    wind_sideways: f32,
    opacity: f32,
    near_speed: f32,
    far_speed: f32,
    storm_multiplier: f32,
    particles_per_layer: usize,
    output: *mut f32,
    capacity: usize,
) -> usize {
    const MAX_PER_LAYER: usize = 30;
    const STRIDE: usize = 5;

    if particles_per_layer == 0 || particles_per_layer > MAX_PER_LAYER {
        return 0;
    }
    let count = particles_per_layer * 2;
    if output.is_null() || capacity < count * STRIDE {
        return 0;
    }

    let inputs = [
        progress,
        center_x,
        center_y,
        wind_sideways,
        opacity,
        near_speed,
        far_speed,
        storm_multiplier,
    ];
    if inputs.iter().any(|value| !value.is_finite()) {
        return 0;
    }

    let progress = progress.clamp(0.0, 1.0);
    let opacity = opacity.clamp(0.0, 1.0);
    let storm_multiplier = storm_multiplier.clamp(0.0, 2.0);

    // SAFETY: the caller guarantees a writable buffer of at least 300 floats.
    let output = unsafe { std::slice::from_raw_parts_mut(output, count * STRIDE) };
    let mut cursor = 0;

    for layer in (0..=1).rev() {
        let near = layer == 0;
        let speed = (if near { near_speed } else { far_speed }).clamp(0.0, 120.0);
        let length = if near { 13.0 } else { 7.0 };
        let base_alpha = if near { opacity * 2.05 } else { opacity * 1.25 };

        for index in 0..particles_per_layer {
            let x = center_x - 42.0 + (index % 6) as f32 * 17.0;
            let phase = (progress * speed + index as f32 * 0.37).rem_euclid(1.0);
            let y = center_y + 27.0 + phase * 80.0;
            let fade = (phase * std::f32::consts::PI).sin().max(0.0);

            output[cursor] = x;
            output[cursor + 1] = y;
            output[cursor + 2] = length;
            output[cursor + 3] = (base_alpha * storm_multiplier * fade).clamp(0.0, 1.0);
            output[cursor + 4] = wind_sideways * 10.0;
            cursor += STRIDE;
        }
    }

    count
}

#[cfg(test)]
mod ffi_tests {
    use super::*;

    #[test]
    fn ffi_batch_writes_sixty_finite_particles() {
        let mut output = [0.0_f32; 300];
        // SAFETY: output is a writable 300-float buffer.
        let written = unsafe {
            pasos_rain_particles(
                0.4,
                160.0,
                220.0,
                0.3,
                0.4,
                30.0,
                20.0,
                1.0,
                30,
                output.as_mut_ptr(),
                output.len(),
            )
        };
        assert_eq!(written, 60);
        assert!(output.iter().all(|value| value.is_finite()));
        assert_eq!(output[2], 7.0);
        assert_eq!(output[152], 13.0);
    }

    #[test]
    fn ffi_batch_rejects_invalid_buffers_and_inputs() {
        let mut output = [0.0_f32; 299];
        // SAFETY: pointer is valid, but the supplied capacity is deliberately too small.
        let short = unsafe {
            pasos_rain_particles(
                0.4,
                160.0,
                220.0,
                0.3,
                0.4,
                30.0,
                20.0,
                1.0,
                30,
                output.as_mut_ptr(),
                output.len(),
            )
        };
        assert_eq!(short, 0);

        let mut full = [0.0_f32; 300];
        // SAFETY: full is a writable 300-float buffer.
        let invalid = unsafe {
            pasos_rain_particles(
                f32::NAN,
                160.0,
                220.0,
                0.3,
                0.4,
                30.0,
                20.0,
                1.0,
                30,
                full.as_mut_ptr(),
                full.len(),
            )
        };
        assert_eq!(invalid, 0);
    }
}
