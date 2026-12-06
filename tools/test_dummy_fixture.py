"""Shared VM mock of the TestMode dummy registry (Systems1: TestUnit_IsDummy,
TestDummyMode, TestDummyController). Fixtures keep setting TestUnit /
TestAllyUnit and their controllers; the registry reads them live."""
from collections import defaultdict


class _Controllers:
    def __init__(self, g):
        self.g = g
        self.extra = {}

    def __getitem__(self, i):
        if i in self.extra:
            return self.extra[i]
        if i == self.g.get('TestUnitPlayerId', 6):
            return self.g.get('TestUnitController')
        if i == self.g.get('TestAllyUnitPlayerId', 1):
            return self.g.get('TestAllyUnitController')
        return None

    def __setitem__(self, i, value):
        self.extra[i] = value


def install(g):
    def is_dummy(u):
        return bool(g.get('TestMode')) and u is not None and (u is g.get('TestUnit') or u is g.get('TestAllyUnit'))
    g['TestUnit_IsDummy'] = is_dummy
    g['TestDummyController'] = _Controllers(g)
    g['TestDummyMode'] = defaultdict(int)
    g.setdefault('TestUnitPickEnemy', 1)
    g.setdefault('TestUnitPickAlly', 2)
