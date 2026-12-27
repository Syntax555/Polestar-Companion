"""Structural deadlocks among unambiguous positive quest prerequisites."""
from collections import defaultdict

from .catalogs import positive, require


def _finish_order(edges):
    """Iterative DFS postorder avoids a recursion limit on long chains."""
    seen, order = set(), []
    for root in edges:
        if root in seen:
            continue
        seen.add(root)
        stack = [(root, iter(edges[root]))]
        while stack:
            node, children = stack[-1]
            child = next(children, None)
            if child is None:
                order.append(node)
                stack.pop()
            elif child not in seen:
                seen.add(child)
                stack.append((child, iter(edges[child])))
    return order


def invalid_cycles(groups: dict[int, tuple[tuple[int, ...], ...]]) -> tuple[tuple[int, ...], ...]:
    """Return cyclic strongly connected components after exhausting possible unlocks.

    Each quest requires every group and each group needs just one member.
    Supply only unambiguous positive prerequisites. An omitted ID or a quest
    without groups is a possible entry point for this structural check.
    """
    waiting, consumers = {}, defaultdict(list)
    for quest, clauses in groups.items():
        waiting[positive(quest)] = set(range(len(clauses)))
        for index, alternatives in enumerate(clauses):
            require(alternatives, "empty alternative group")
            for member in alternatives:
                consumers[positive(member)].append((quest, index))

    # Each reachable member satisfies the whole OR group at most once.
    ready = [quest for quest in consumers if not waiting.get(quest)]
    while ready:
        for quest, index in consumers.get(ready.pop(), ()):
            if index in waiting[quest]:
                waiting[quest].remove(index)
                if not waiting[quest]:
                    ready.append(quest)

    # A satisfied group cannot create a cycle even if another group still blocks.
    edges = {q: {m for i in pending for m in groups[q][i]}
             for q, pending in waiting.items() if pending}
    # Kosaraju's second pass walks the transpose using the existing reverse index.
    seen, cycles = set(), []
    for root in reversed(_finish_order(edges)):
        if root in seen:
            continue
        component, stack = [], [root]
        seen.add(root)
        while stack:
            member = stack.pop()
            component.append(member)
            for quest, index in consumers.get(member, ()):
                if index in waiting[quest] and quest not in seen:
                    seen.add(quest)
                    stack.append(quest)
        if len(component) > 1 or root in edges[root]:
            cycles.append(tuple(sorted(component)))
    return tuple(sorted(cycles))
