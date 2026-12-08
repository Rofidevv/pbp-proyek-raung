from datetime import datetime
from enum import StrEnum

from sqlalchemy import JSON, Enum, ForeignKey, LargeBinary, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .database import Base, sekarang


class Status(StrEnum):
    MENUNGGU = "Menunggu"
    DIPROSES = "Diproses"
    SELESAI = "Selesai"
    DITUTUP = "Ditutup"


# Urutan deklarasi rendah ke mendesak dipakai untuk urut prioritas.
class Urgensi(StrEnum):
    RENDAH = "Rendah"
    SEDANG = "Sedang"
    MENDESAK = "Mendesak"


# Kolom ruang hanya menyimpan layak atau tidak_layak; ada_laporan_terbuka dihitung oleh GET /ruang.
class Kelayakan(StrEnum):
    LAYAK = "layak"
    ADA_LAPORAN_TERBUKA = "ada_laporan_terbuka"
    TIDAK_LAYAK = "tidak_layak"


class Urut(StrEnum):
    TERBARU = "terbaru"
    TERLAMA = "terlama"
    PRIORITAS = "prioritas"


def pilihan(*nilai: str) -> Enum:
    # native_enum=False: VARCHAR + CHECK, sama di SQLite (tes) dan Postgres (Neon).
    return Enum(*nilai, native_enum=False, create_constraint=True, length=20)


class Ruang(Base):
    __tablename__ = "ruang"

    kode: Mapped[str] = mapped_column(String(20), primary_key=True)
    gedung: Mapped[str] = mapped_column(String(60))
    jadwal_pakai: Mapped[str] = mapped_column(String(200))
    status_kelayakan: Mapped[str] = mapped_column(pilihan(Kelayakan.LAYAK, Kelayakan.TIDAK_LAYAK))
    dibuat_pada: Mapped[datetime] = mapped_column(default=sekarang)


class Laporan(Base):
    __tablename__ = "laporan"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    ruang: Mapped[str] = mapped_column(ForeignKey("ruang.kode", ondelete="CASCADE"), index=True)
    judul: Mapped[str] = mapped_column(String(120))
    deskripsi: Mapped[str] = mapped_column(Text)
    # shortcut: foto (maks 5 MB) disimpan di Neon; pindah ke object storage bila kuota 0,5 GB mendekati penuh
    foto: Mapped[bytes | None] = mapped_column(LargeBinary, deferred=True)
    foto_tipe: Mapped[str | None] = mapped_column(String(50))
    status: Mapped[str] = mapped_column(pilihan(*Status), default=Status.MENUNGGU)
    urgensi: Mapped[str] = mapped_column(pilihan(*Urgensi))
    nim_pelapor: Mapped[str] = mapped_column(String(9))
    # Daftar NIM pendukung; respons API hanya memuat jumlahnya.
    pendukung: Mapped[list[str]] = mapped_column(JSON, default=list)
    dibuat_pada: Mapped[datetime] = mapped_column(default=sekarang)
    diubah_pada: Mapped[datetime] = mapped_column(default=sekarang, onupdate=sekarang)

    tindak_lanjut: Mapped[list["TindakLanjut"]] = relationship(
        back_populates="laporan",
        cascade="all, delete-orphan",
        order_by=lambda: (TindakLanjut.dibuat_pada.desc(), TindakLanjut.id.desc()),
    )

    @property
    def dukungan(self) -> int:
        return len(self.pendukung)

    # foto_tipe, bukan foto: kolom foto deferred dan isinya sampai 5 MB.
    @property
    def foto_url(self) -> str | None:
        return f"/laporan/{self.id}/foto" if self.foto_tipe else None


class TindakLanjut(Base):
    __tablename__ = "tindak_lanjut"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    laporan_id: Mapped[int] = mapped_column(ForeignKey("laporan.id", ondelete="CASCADE"), index=True)
    catatan_sarpras: Mapped[str] = mapped_column(Text)
    ditutup_oleh_pelapor: Mapped[bool] = mapped_column(default=False)
    dibuat_pada: Mapped[datetime] = mapped_column(default=sekarang)

    laporan: Mapped[Laporan] = relationship(back_populates="tindak_lanjut")
