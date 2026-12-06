require "minitest/autorun"
require_relative "../lib/triz_matrix"

class TrizMatrixTest < Minitest::Test
  def test_problem_idleri_benzersiz
    ids = TrizMatrix::PROBLEMS.map { |p| p[:id] }
    assert_equal ids.uniq.size, ids.size
  end

  def test_her_problem_icin_celiski_listesi_var_ve_diger_secenegi_var
    TrizMatrix::PROBLEMS.each do |p|
      celiskiler = TrizMatrix.contradictions_for(p[:id])
      refute_empty celiskiler
      assert_includes celiskiler.map { |c| c[:id] }, TrizMatrix::OTHER_ID
    end
  end

  def test_cozumler_diger_secenegi_icerir
    assert_includes TrizMatrix::SOLUTIONS.map { |s| s[:id] }, TrizMatrix::OTHER_ID
  end

  def test_bilinmeyen_problem_icin_fallback_doner
    celiskiler = TrizMatrix.contradictions_for("BILINMEYEN")
    refute_nil celiskiler
  end
end
