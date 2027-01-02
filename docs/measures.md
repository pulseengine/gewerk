# Measures

**The limits below are goals. Nothing here has been measured with gewerk yet.** The first numbers come from one real chain, built with gewerk and with today's build on the same machine.

## Speed, memory, disk

| Measure | Goal | When it counts as failed |
|---|---|---|
| Nothing changed | under 1 second | over 3 seconds |
| Time saved over a week of real commits | at least a third | less than a third: then gewerk isn't worth it |
| Extra time when everything is new | under 5 % | over 10 % |
| Peak memory of gewerk itself | under 100 MiB | over 250 MiB |
| Disk space of the store | stays under the set limit | over the limit once |
| Misses with a named reason | all | one miss without a reason |

The hit rate is recorded, but it isn't a goal. A high rate is easy to reach by reusing too much.

## Outside packages: where we start

Counted on 1 January 2027 in eleven of our repositories, for one platform and default features. Packages used by several projects are counted each time, unless it says otherwise.

| | Number |
|---|---|
| Outside packages in the lock files | 2,946 |
| Needed to build the programs | 1,518 |
| Of these, different packages and versions | 879 |
| Different names among them | 530 |

In sixteen repositories, 286 of 3,545 commits since 1 October changed an outside package. That is 8 %. In the other 92 % nothing from outside has to be built again, as long as compiler, target and settings stay the same.

## Trust

| Measure | Goal |
|---|---|
| Wrong reuse: with and without the store the bytes differ | 0, one case switches reuse off |
| Planted faults that are noticed | all of them, count shown |
| Released files with a full trace to requirement, source and tools | all |
| Steps shown as "not checked" | shown as a number, never hidden |

## SLSA

[SLSA 1.2](https://slsa.dev/spec/v1.2/build-requirements) describes how far a build can be trusted.

- **Your own machine:** at most build level L1. Level L2 and above need a hosted build platform.
- **Releases:** the goal is L3. That needs builds that can't influence each other, and a signing key the build steps can't reach.
- **Cache:** at L3, one build must not be able to put false entries into a cache that another build uses, and the output must be the same with and without the cache. That is why releases take nothing from the store.
- SLSA says how something was built. It doesn't say that the right thing was built or that it works. The trace to requirements, tests and proofs covers that part.
