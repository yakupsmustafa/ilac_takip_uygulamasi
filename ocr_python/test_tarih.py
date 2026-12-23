import unittest

from tarih_ayristir import tarih_bul


class TarihTest(unittest.TestCase):
    def test_ornekler(self):
        for metin, beklenen in [
            ("SKT: 11/2027 LOT: A1234", "2027-11"),
            ("EXP 03.2028", "2028-03"),
            ("Son Kullanma Tarihi 15.06.2027", "2027-06"),
            ("S.K.T. 1O/2026", "2026-10"),
            ("EXP NOV 2027", "2027-11"),
            ("SCAD 05/28", "2028-05"),
            ("SKt 07 07 2025", "2025-07"),
        ]:
            with self.subTest(metin=metin):
                self.assertEqual(tarih_bul(metin), (beklenen, "anahtar"))

    def test_belirsiz(self):
        self.assertEqual(tarih_bul("SKT 05/2028 EXP 06/2028"), (None, "belirsiz"))
        self.assertEqual(tarih_bul("EXP 31.02.2027"), (None, "belirsiz"))
        self.assertEqual(tarih_bul("SKT 01/2028 EXP 01/2028"), ("2028-01", "anahtar"))
        self.assertEqual(tarih_bul("SKT LOT 06/2027")[1], "genel")
        self.assertEqual(tarih_bul("EXPERT 06/2027")[1], "genel")
        self.assertEqual(tarih_bul("ÜRT 03/2021 SKT: 08.2024"), ("2024-08", "anahtar"))
        self.assertEqual(tarih_bul("LOT 123 2027-09"), ("2027-09", "genel"))
        self.assertEqual(tarih_bul("ABIMONO 600 MG"), (None, None))
        self.assertEqual(tarih_bul("LOT 07 07 2025"), (None, None))
