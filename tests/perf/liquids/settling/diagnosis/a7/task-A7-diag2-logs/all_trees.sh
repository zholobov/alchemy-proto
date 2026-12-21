#!/bin/bash
# Each tree's own tests of the nine items, two trees at a time.
S=/private/tmp/claude-501/s/920716249564/scratchpad/a7diag2
one() {
  t=$1
  LIMIT=900 $S/scripts/r.sh $t own_rest_$t runner.gd test_liquid_bridge_rest.gd _test_water_laid_on_mercury_three_ways _test_refused_portion_is_built_at_every_tick _test_carried_portion_is_built_until_it_enters _test_fifth_substance_three_ways
  LIMIT=900 $S/scripts/r.sh $t own_other_$t runner.gd test_liquid_pool.gd _test_pool_tail_waits_tick_after_tick
  LIMIT=900 $S/scripts/r.sh $t own_scen_$t runner.gd test_liquid_scenarios.gd _test_scenario_4_bubble_to_atmosphere:figures
  LIMIT=900 $S/scripts/r.sh $t own_tick_$t runner.gd test_cell_tick.gd _test_light_pile_under_water_rises
  LIMIT=900 $S/scripts/r.sh $t own_inp_$t runner.gd test_liquid_inputs.gd _test_spigot_held_on_in_the_cauldron
}
one wt & a=$!; one t_84ef44e & b=$!; wait $a $b
one t_65e9fc6 & a=$!; one t_43c6e87 & b=$!; wait $a $b
one t_f2d2e90 & a=$!; one t_1ef7c17 & b=$!; wait $a $b
echo all done
