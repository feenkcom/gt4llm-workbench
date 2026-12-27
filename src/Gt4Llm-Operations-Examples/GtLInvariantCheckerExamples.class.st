"
I test that the randomized invariant checker ({{gtClass:GtLInvariantChecker}}) keeps every invariant of the operation core over short runs of seeds.

- Short runs: seeds 1 to 25 keep every invariant, with chaos and without it ({{gtMethod:GtLInvariantCheckerExamples>>#aShortRunOfTheCheckerKeepsEveryInvariant}}); a longer run is the same loop over more seeds.
- Kept seeds: each seed that found a violation is kept as an example of its own, whose comment names the deterministic example that pins the fault ({{gtMethod:GtLInvariantCheckerExamples>>#seed60KeepsEveryInvariant}})
- The checker itself: a lock left held by a process that ended is a violation, not a hang ({{gtMethod:GtLInvariantCheckerExamples>>#aLockLeftHeldByAnEndedProcessIsAViolationNotAHang}}).

A seed replays its actions, not always their interleaving, and its actions change when the checker changes: the seed examples are regression runs, and the deterministic examples are the proof.

Each example answers its checker (a short run, one per seed), which has no view of its own: inspect its actions and violations.
"
Class {
	#name : 'GtLInvariantCheckerExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Examples-Running',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Running'
}

{ #category : 'examples' }
GtLInvariantCheckerExamples >> aLockLeftHeldByAnEndedProcessIsAViolationNotAHang [
	"The checker's lock left held by a process that ended (as by an operation process terminated in its compensation whose unwinding did not release it): a wait for it ends after 3 s with an I6 violation that names that process, and the block runs under a new lock, so the run reports it instead of waiting forever."

	<gtExample>
	| aChecker aLock anEnded aWaiter anAnswer aDeadline |
	aChecker := GtLInvariantChecker seed: 1.
	anEnded := [ nil ] newProcess.
	anEnded name: 'Operation launcher-vm2-2'.
	GtLOperation terminateProcess: anEnded.
	self assert: anEnded isTerminated.
	aLock := Mutex new.
	(aLock instVarNamed: 'semaphore') wait.
	aLock instVarNamed: 'owner' put: anEnded.
	aChecker instVarNamed: 'lock' put: aLock.
	aWaiter := [ anAnswer := aChecker critical: [ 42 ] ]
			forkAt: Processor activeProcess priority - 1
			named: 'GtLInvariantCheckerExamples waiter'.
	aDeadline := Time millisecondClockValue + 6000.
	[ aWaiter isTerminated or: [ Time millisecondClockValue > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 10) wait ].
	GtLOperation terminateProcess: aWaiter.
	self assert: anAnswer equals: 42.
	self
		assert: aChecker violations asArray
		equals: #('I6 the checker''s lock was held for 3 s by Operation launcher-vm2-2 (ended)').
	^ aChecker
]

{ #category : 'examples' }
GtLInvariantCheckerExamples >> aShortCalmRunOfTheCheckerKeepsEveryInvariant [
	"Seeds 1 to 25 without the chaos actions."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 a short calm run of the checker keeps every invariant'>
	^ (1 to: 25)
		collect: [ :each | 
			| aChecker |
			aChecker := GtLInvariantChecker calmSeed: each.
			self assert: aChecker run isEmpty description: [ each printString , ': ' , (', ' join: aChecker violations) ].
			aChecker ]
]

{ #category : 'examples' }
GtLInvariantCheckerExamples >> aShortRunOfTheCheckerKeepsEveryInvariant [
	"Seeds 1 to 25 with chaos; a longer run is the same loop over more seeds, in a background process."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 a short run of the checker keeps every invariant'>
	^ (1 to: 25) collect: [ :each | self assertSeed: each ]
]

{ #category : 'fixtures' }
GtLInvariantCheckerExamples >> assertCalmSeed: anInteger [
	| aChecker |
	aChecker := GtLInvariantChecker calmSeed: anInteger.
	self assert: aChecker run isEmpty description: [ anInteger printString , ': ' , (', ' join: aChecker violations) , ' after ' , (', ' join: aChecker actions) ].
	^ aChecker
]

{ #category : 'fixtures' }
GtLInvariantCheckerExamples >> assertSeed: anInteger [
	| aChecker |
	aChecker := GtLInvariantChecker seed: anInteger.
	self assert: aChecker run isEmpty description: [ anInteger printString , ': ' , (', ' join: aChecker violations) , ' after ' , (', ' join: aChecker actions) ].
	^ aChecker
]

{ #category : 'examples - seeds' }
GtLInvariantCheckerExamples >> calmSeed350KeepsEveryInvariant [
	"Once found, without chaos, a restore that read epoch 0 below 2 after the rotations left only refused lines. GtLOperationJournalExamples>>#aGenerationOfOnlyRefusalsKeepsTheEpoch shows the fix. The seed runs another sequence since the checker grew."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 calm seed350 keeps every invariant'>
	^ self assertCalmSeed: 350
]

{ #category : 'examples - seeds' }
GtLInvariantCheckerExamples >> seed1377KeepsEveryInvariant [
	"Once found a fresh restore that read epoch 0 below the 4 the lines had carried, after the rotations had dropped the operations of the old generation with their epochs (I5). GtLOperationJournalExamples>>#aRotationKeepsTheEpochAndTheLinesOfWhatDidNotEnd shows the fix. The seed runs another sequence since the checker grew."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 seed1377 keeps every invariant'>
	^ self assertSeed: 1377
]

{ #category : 'examples - seeds' }
GtLInvariantCheckerExamples >> seed19KeepsEveryInvariant [
	"Once found an operation that started in the old generation and ended in the current file dropped by the rotation, its later lines left without a started line (I3). GtLOperationJournalExamples>>#aRotationKeepsTheEpochAndTheLinesOfWhatDidNotEnd shows the fix. The seed runs another sequence since the checker grew."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 seed19 keeps every invariant'>
	^ self assertSeed: 19
]

{ #category : 'examples - seeds' }
GtLInvariantCheckerExamples >> seed6021KeepsEveryInvariant [
	"Once found a rotation, after one that a terminate cut once it removed the old generation, that removed the new one with the lines of an operation still open (I3). GtLOperationJournalExamples>>#aRotationAfterOneCutBeforeItsRenameKeepsTheOpenLines shows the fix. The seed runs another sequence since the checker grew."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 seed6021 keeps every invariant'>
	^ self assertSeed: 6021
]

{ #category : 'examples - seeds' }
GtLInvariantCheckerExamples >> seed60KeepsEveryInvariant [
	"Once found an end numbered like the line before it, after a terminate right after that line's bytes, so a reader skipped the end and a restore read an epoch below it (I5). GtLOperationCancelExamples>>#anOperationTerminatedRightAfterALineEndsWithTheNextNumber shows the fix. The seed runs another sequence since the checker grew."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 seed60 keeps every invariant'>
	^ self assertSeed: 60
]

{ #category : 'examples - seeds' }
GtLInvariantCheckerExamples >> seed6759KeepsEveryInvariant [
	"Once found a restore that read epoch 0 below 6 after two rotations left only refused lines, which carry no epoch (I5). GtLOperationJournalExamples>>#aGenerationOfOnlyRefusalsKeepsTheEpoch shows the fix. The seed runs another sequence since the checker grew."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 seed6759 keeps every invariant'>
	^ self assertSeed: 6759
]

{ #category : 'examples - seeds' }
GtLInvariantCheckerExamples >> seed7615KeepsEveryInvariant [
	"Once found a fault of the checker itself: a terminate of the writer right after the bytes of an ended line left the line in the file but not in the checker's record, so the checker reported the operation lost (I3). GtLInvariantCheckedJournal>>#write: now records in an ensure. The seed runs another sequence since the checker grew."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 seed7615 keeps every invariant'>
	^ self assertSeed: 7615
]

{ #category : 'examples - seeds' }
GtLInvariantCheckerExamples >> seed780KeepsEveryInvariant [
	"Once found, with a rotation at 1808 bytes, lines of an operation without its started line (I3) and a restore at epoch 0 (I5), after a terminate right after a line's bytes. GtLOperationCancelExamples>>#anOperationTerminatedRightAfterALineEndsWithTheNextNumber shows the fix. The seed runs another sequence since the checker grew."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.7 seed780 keeps every invariant'>
	^ self assertSeed: 780
]
