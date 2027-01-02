#define DISEASE_LIMIT 1
#define VIRUS_SYMPTOM_LIMIT 6

//Visibility Flags
#define HIDDEN_SCANNER (1<<0)
#define HIDDEN_PANDEMIC (1<<1)
#define HIDDEN_BOOK (1<<2)

//Bitfield for Visibility Flags
DEFINE_BITFIELD(visibility_flags, list(
	"HIDDEN_FROM_ANALYZER" = HIDDEN_SCANNER,
	"HIDDEN_FROM_PANDEMIC" = HIDDEN_PANDEMIC,
	"HIDDEN_FROM_BOOK" = HIDDEN_BOOK,
))

//Disease Flags
#define CURABLE (1<<0)
#define CAN_CARRY (1<<1)
#define CAN_RESIST (1<<2)
#define CHRONIC (1<<3)
/// Instead of instantly curing the disease, cures will simply reduce the stage
#define INCREMENTAL_CURE (1<<4)

//Spread Flags
#define DISEASE_SPREAD_SPECIAL (1<<0)
#define DISEASE_SPREAD_NON_CONTAGIOUS (1<<1)
#define DISEASE_SPREAD_BLOOD (1<<2)
#define DISEASE_SPREAD_CONTACT_FLUIDS (1<<3)
#define DISEASE_SPREAD_CONTACT_SKIN (1<<4)
#define DISEASE_SPREAD_AIRBORNE (1<<5)

//Bitfield for Spread Flags
DEFINE_BITFIELD(spread_flags, list(
	"SPREAD_SPECIAL" = DISEASE_SPREAD_SPECIAL,
	"SPREAD_NON_CONTAGIOUS" = DISEASE_SPREAD_NON_CONTAGIOUS,
	"SPREAD_BLOOD" = DISEASE_SPREAD_BLOOD,
	"SPREAD_FLUIDS" = DISEASE_SPREAD_CONTACT_FLUIDS,
	"SPREAD_SKIN_CONTACT" = DISEASE_SPREAD_CONTACT_SKIN,
	"SPREAD_AIRBORNE" = DISEASE_SPREAD_AIRBORNE,
))

//Severity Defines
/// Diseases that buff, heal, or at least do nothing at all
#define DISEASE_SEVERITY_POSITIVE "Positive"
/// Diseases that may have annoying effects, but nothing disruptive (sneezing)
#define DISEASE_SEVERITY_NONTHREAT "Harmless"
/// Diseases that can annoy in concrete ways (dizziness)
#define DISEASE_SEVERITY_MINOR "Minor"
/// Diseases that can do minor harm, or severe annoyance (vomit)
#define DISEASE_SEVERITY_MEDIUM "Medium"
/// Diseases that can do significant harm, or severe disruption (brainrot)
#define DISEASE_SEVERITY_HARMFUL "Harmful"
/// Diseases that can kill or maim if left untreated (flesh eating, blindness)
#define DISEASE_SEVERITY_DANGEROUS "Dangerous"
/// Diseases that can quickly kill an unprepared victim (fungal tb, gbs)
#define DISEASE_SEVERITY_BIOHAZARD "BIOHAZARD"
/// Diseases that are uncurable (hms)
#define DISEASE_SEVERITY_UNCURABLE "Uncurable"

// Severity Guaranteed Cycles or how quickly natural recovery ramps up against diseases of each severity.
/// Positive diseases should not self-cure by themselves, but if they do, they cure fast
#define DISEASE_CYCLES_POSITIVE 15
#define DISEASE_CYCLES_NONTHREAT 110
#define DISEASE_CYCLES_MINOR 100
#define DISEASE_CYCLES_MEDIUM 90
#define DISEASE_CYCLES_DANGEROUS 80
#define DISEASE_CYCLES_HARMFUL 70
#define DISEASE_CYCLES_BIOHAZARD 60

//Natural Immunity/Recovery Balance Levers
/// Recovery Constant - starting point, 'base' recovery when you get initially infected.
//// Minimum stage_prob is 1 for most advanced diseases. Don't raise it above that if you don't want those diseases to start naturally curing themselves.
#define DISEASE_RECOVERY_CONSTANT 0
/// Recovery Scaling - the divisor of the number of adjusted cycles at max_stages divided by Severity Guaranteed Cycles.
//// Raise to make over-time scaling more aggressive as you get further away from Severity Guaranteed Cycles.
//// Basically, once you hit Severity Guaranteed Cycles or equivalent, this will be your flat recovery chance, increasing by 1% for every Severity Guaranteed Cycles/this value cycles. So, if SGC = 30 and this = 3, every 10 cycles should give you another 1% per-cycle chance to recover.
#define DISEASE_RECOVERY_SCALING 2
/// Slowdown Recovery Bonus - set this to the maximum extra chance per tick you want people to get to recover from spaceacillin or other slowdown/virus resistance effects
#define DISEASE_SLOWDOWN_RECOVERY_BONUS 2
/// Slowdown Recovery Bonus Duration - set this to the maximum # of cycles you want things that cause slowdown/virus resistance to be able to add a bonus up to DISEASE_SLOWDOWN_RECOVERY_BONUS.
//// Scales down linearly over time.
#define DISEASE_SLOWDOWN_RECOVERY_BONUS_DURATION 120
/// Nutrition Recovery Bonus
//// Flat bonus to recovery chance if fed. Scales with nutrition, up to this amount. Raise to make nutrition matter more.
#define DISEASE_NUTRITION_RECOVERY_BONUS 1.5
//// Flat penalty to recovery chance if starving. Scales with nutrition, up to this amount. Raise to make nutrition matter more.
#define DISEASE_NUTRITION_RECOVERY_PENALTY 3
/// Good Sleeping Recovery Bonus - additive benefits for various types of good sleep (blanket, bed, darkness, pillows.)
//// Raise to make each factor add this much chance to recover.
#define DISEASE_GOOD_SLEEPING_RECOVERY_BONUS 1.2
/// Sleeping Recovery Multiplier - multiplies ALL recovery chance effects by this amount.
//// Set to 1 for no effect on recovery chances from sleeping.
#define DISEASE_SLEEPING_RECOVERY_MULTIPLIER 3
/// Symptom Offset Duration - number of cycles over which sleeping/having spaceacillin or a slowdown effect can prevent symptoms appearing
//// Set to maximum # of cycles you want to be able to offset symptoms. Scales down linearly over time.
#define DISEASE_SYMPTOM_OFFSET_DURATION 200
/// Symptom Offset Limit Cure Chance Multiplier - number we multiply our cure chance by to determine the maximum chance for the virus to fail to work each tick when under a slowdown effect.
//// Raise to make slowdown effects provide stronger temporary relief against resistant viruses
#define DISEASE_OFFSET_LIMIT_CURE_CHANCE_MULTIPLIER 7
/// Symptom Frequency Modifier
//// Raise to make symptoms fire less frequently, lower to make them fire more frequently. Keep at 0 or above.
#define DISEASE_SYMPTOM_FREQUENCY_MODIFIER 1
/// Symptom Immunity Recovery Bonus
/// Raise to make recovering from similar diseases more harshly affect future similar ones (like smallpox and cowpox)
#define DISEASE_SYMPTOM_IMMUNITY_RECOVERY_BONUS 1.5
