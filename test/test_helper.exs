# The whole suite runs by default, including the acceptance tests ported from
# upstream libwbxml 0.11.10: `:golden` (byte-exact comparisons against the
# frozen C reference output), `:roundtrip` (the launchTests.sh harness) and
# `:fuzz`. Together they take about ten seconds.
ExUnit.start()
