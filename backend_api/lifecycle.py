"""
Machine à états et règles métier du cycle de vie des signalements (P1).
Source unique de vérité côté backend.
"""
from typing import Dict, List, Optional, Set, Tuple

STATUS_RECEIVED = "RECEIVED"
STATUS_UNDER_REVIEW = "UNDER_REVIEW"
STATUS_IN_PROGRESS = "IN_PROGRESS"
STATUS_RESOLVED = "RESOLVED"
STATUS_REJECTED = "REJECTED"

ALL_STATUSES: Set[str] = {
    STATUS_RECEIVED,
    STATUS_UNDER_REVIEW,
    STATUS_IN_PROGRESS,
    STATUS_RESOLVED,
    STATUS_REJECTED,
}

TERMINAL_STATUSES: Set[str] = {STATUS_RESOLVED, STATUS_REJECTED}

STATUS_LABELS_FR: Dict[str, str] = {
    STATUS_RECEIVED: "Reçu",
    STATUS_UNDER_REVIEW: "En cours d'examen",
    STATUS_IN_PROGRESS: "En cours de traitement",
    STATUS_RESOLVED: "Résolu",
    STATUS_REJECTED: "Rejeté",
}

ALLOWED_TRANSITIONS: Dict[str, Set[str]] = {
    STATUS_RECEIVED: {STATUS_UNDER_REVIEW, STATUS_REJECTED},
    STATUS_UNDER_REVIEW: {STATUS_IN_PROGRESS, STATUS_REJECTED},
    STATUS_IN_PROGRESS: {STATUS_RESOLVED},
    STATUS_RESOLVED: set(),
    STATUS_REJECTED: set(),
}

# Rôles autorisés à faire évoluer le statut d'un signalement
PRIVILEGED_ROLES: Set[str] = {"admin", "moderator"}

MIN_REJECTION_REASON_LEN = 5
MAX_REJECTION_REASON_LEN = 500
MAX_COMMENT_LEN = 500


def normalize_status(raw_status: Optional[str]) -> str:
    """Normalise un statut (compatibilité ascendante : 'ouvert' -> 'RECEIVED')."""
    if not raw_status:
        return STATUS_RECEIVED
    cleaned = str(raw_status).strip()
    upper = cleaned.upper()
    if upper in ALL_STATUSES:
        return upper
    if cleaned.lower() in {"ouvert", "open", "recu", "reçu"}:
        return STATUS_RECEIVED
    return STATUS_RECEIVED


def raw_db_values_for_status(canonical: str) -> List[str]:
    """Retourne les valeurs brutes en base correspondant au statut canonique (pour WHERE atomique)."""
    if canonical == STATUS_RECEIVED:
        return [STATUS_RECEIVED, "ouvert"]
    return [canonical]


def validate_transition(
    current_status: Optional[str],
    new_status: Optional[str],
    reason: Optional[str] = None,
    comment: Optional[str] = None,
) -> Tuple[bool, Optional[str], Optional[int], str, Optional[str], Optional[str]]:
    """
    Valide une transition de statut.
    Retourne (ok, error_message, http_code, normalized_new_status, clean_reason, clean_comment).
    """
    curr = normalize_status(current_status)
    raw_new = (new_status or "").strip().upper()
    if raw_new not in ALL_STATUSES:
        return (
            False,
            f"Statut cible invalide : '{new_status}'. Valeurs autorisées : {', '.join(sorted(ALL_STATUSES))}.",
            400,
            raw_new,
            None,
            None,
        )

    if curr == raw_new:
        return (
            False,
            f"Le signalement est déjà au statut '{STATUS_LABELS_FR[curr]}'.",
            409,
            raw_new,
            None,
            None,
        )

    allowed = ALLOWED_TRANSITIONS.get(curr, set())
    if raw_new not in allowed:
        return (
            False,
            f"Transition interdite de '{STATUS_LABELS_FR[curr]}' ({curr}) vers '{STATUS_LABELS_FR[raw_new]}' ({raw_new}).",
            409,
            raw_new,
            None,
            None,
        )

    clean_comment = (comment or "").strip() or None
    if clean_comment and len(clean_comment) > MAX_COMMENT_LEN:
        return (
            False,
            f"Le commentaire ne doit pas dépasser {MAX_COMMENT_LEN} caractères.",
            400,
            raw_new,
            None,
            None,
        )

    clean_reason = (reason or "").strip() or None
    if raw_new == STATUS_REJECTED:
        if not clean_reason or len(clean_reason) < MIN_REJECTION_REASON_LEN:
            return (
                False,
                f"Un motif de rejet explicite est obligatoire (minimum {MIN_REJECTION_REASON_LEN} caractères).",
                400,
                raw_new,
                None,
                clean_comment,
            )
        if len(clean_reason) > MAX_REJECTION_REASON_LEN:
            return (
                False,
                f"Le motif de rejet ne doit pas dépasser {MAX_REJECTION_REASON_LEN} caractères.",
                400,
                raw_new,
                None,
                clean_comment,
            )
    else:
        clean_reason = None

    return True, None, None, raw_new, clean_reason, clean_comment


def status_label(status: Optional[str]) -> str:
    return STATUS_LABELS_FR.get(normalize_status(status), "Reçu")
