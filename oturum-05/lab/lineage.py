"""dbt'nin son çalıştırmasından OpenLineage olayları üretir.

dbt klasöründe çalışır:  /opt/lab/airflow/bin/python ../lab/lineage.py
Betik, dbt'nin target klasörüne yazdığı manifest.json ve run_results.json dosyalarını okur. Her model ve her
modelin testleri için bir başlangıç ve bir bitiş olayı üretir; olayları target/openlineage.json dosyasına, her
satıra bir olay olarak yazar. Olayları OpenLineage'in dbt entegrasyonu (openlineage-integration-common) üretir.
"""
import json
import sys
from pathlib import Path

from openlineage.client.serde import Serde
from openlineage.common.provider.dbt.local import DbtLocalArtifactProcessor

PROJE = Path.cwd()
if not (PROJE / "dbt_project.yml").exists():
    print("dbt_project.yml bulunamadı. Betik dbt klasöründe çalışır: cd dbt")
    sys.exit(1)
if not (PROJE / "target" / "run_results.json").exists():
    print("target/run_results.json bulunamadı. Önce dbt-core run ya da dbt-core build çalışır.")
    sys.exit(1)


class LabIsleyici(DbtLocalArtifactProcessor):
    """Tablolar lab kataloğunda durur; veri setlerinin ad alanı katalog adıdır."""

    def extract_namespace(self, profile):
        return "lakehouse"


isleyici = LabIsleyici(producer="https://github.com/veri-muhendisligi-bootcamp/istanbul-mobilite-veri-platformu",
                       job_namespace="mobilite", project_dir=str(PROJE), skip_errors=True)
olaylar = isleyici.parse().events()
hedef = PROJE / "target" / "openlineage.json"
with hedef.open("w", encoding="utf-8") as dosya:
    for olay in olaylar:
        dosya.write(json.dumps(json.loads(Serde.to_json(olay)), ensure_ascii=False) + "\n")
print(f"{len(olaylar)} OpenLineage olayı yazıldı: target/openlineage.json")
