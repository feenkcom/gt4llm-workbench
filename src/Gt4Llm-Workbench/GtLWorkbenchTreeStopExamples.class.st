"
I am the examples of the stop of a process tree with real /bin/sh processes in a temporary folder: the tree is snapshotted before TERM, the wait is for all of it, and a grandchild that ignores TERM is KILLed by identity after its parent is gone.
"
Class {
	#name : 'GtLWorkbenchTreeStopExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> cancelStopsAnOrphanedGrandchildThatIgnoresTerm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/client-6.6 a cancel snapshots the trees of the operation''s children before its TERM and owns their members, so the operation''s stop KILLs a grandchild that ignored TERM and was orphaned when its parent died'>
	| aWorkbench aRunner aWorkSession anOperation aRoot aChild aGrandchild |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := GtLWorkbenchImageSourceExamples new stoppedCopyIn: aWorkbench.
	aRunner := aWorkbench environment processRunner.
	aRoot := aRunner newProcess: #long command: nil.
	aChild := aRunner newChildOf: aRoot kind: #other.
	aGrandchild := aRunner newChildOf: aChild kind: #other.
	aGrandchild beHanging.
	anOperation := GtLWorkSessionOperation
			kindKey: #refreshImage
			workSession: aWorkSession.
	anOperation own: aRoot identity.
	anOperation cancel.
	self assert: (aRunner processes includesKey: aRoot pid) not.
	self assert: (aRunner processes includesKey: aChild pid) not.
	self assert: (aRunner processes includesKey: aGrandchild pid).
	anOperation stopOwnedChildren.
	self assert: (aRunner processes includesKey: aGrandchild pid) not.
	self assert: aGrandchild signals last equals: 'KILL'.
	self assert: anOperation children isEmpty.
	^ aGrandchild signals
]

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> termIgnoringGrandchildIsKilledByIdentity [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/rule-10 terminate snapshots the process tree, sends TERM to all of it, waits until all of it is gone and KILLs the survivors by identity; a grandchild that ignores TERM does not outlive the stop'>
	| aRunner aDirectory anIdentity theTree anOutcome |
	aRunner := GtLProcessRunner new.
	aDirectory := (FileLocator temp / ('gtl-tree-' , UUID new asString36))
			ensureCreateDirectory.
	theTree := #().
	[ anIdentity := aRunner
			startLong: (GtLCommand
					executable: '/bin/sh'
					arguments: #('-c' '/bin/sh -c ''trap "" TERM; /bin/sleep 63; /bin/echo done'' & /bin/sleep 62'))
			exitCodeFile: aDirectory / 'tree.exit'.
	(GtLWaiter new
		pollInterval: 20 milliSeconds;
		waitUntil: [ (aRunner descendantsOf: anIdentity pid) size >= 4 ]
			timeout: 3 seconds)
		ifFalse: [ ^ self error: 'the shells did not start their sleeps' ].
	theTree := aRunner treeOf: anIdentity.
	anOutcome := aRunner
			terminate: anIdentity
			waiter: (GtLWaiter new
					pollInterval: 20 milliSeconds;
					yourself)
			timeout: 1 second.
	self assert: anOutcome equals: #killed.
	self
		assert: (GtLWaiter new
				pollInterval: 20 milliSeconds;
				waitUntil: [ theTree noneSatisfy: [ :each | each isAliveIn: aRunner ] ]
					timeout: 2 seconds) ]
		ensure: [ theTree reverseDo: [ :each | aRunner signal: 'KILL' identity: each ].
			aDirectory ensureDeleteAll ].
	^ theTree
]

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> treeMemberIsNamedByTheStartTimeOfItsListing [
	"The tree is read from one listing of pid, ppid and start time. Here pid 300 ended and the OS gave it again before a second ps could ask for its start time: the member is still named by the start time it had in the listing, so the new process that has its pid is never signalled for it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 pid, ppid and start time in one listing'>
	| aRunner theTree |
	aRunner := GtLListingShortRunner new.
	aRunner
		answer: '  100     1 Thu Dec  3 01:00:00 2026
  200   100 Thu Dec  3 01:00:05 2026
  300   200 Thu Dec  3 01:00:09 2026
  400     1 Thu Dec  3 01:00:20 2026'
		toArguments: #('-A' '-o' 'pid=,ppid=,lstart=').
	aRunner
		answer: 'Thu Dec  3 01:00:00 2026'
		toArguments: #('-o' 'lstart=' '-p' '100').
	aRunner
		answer: 'Thu Dec  3 01:00:05 2026'
		toArguments: #('-o' 'lstart=' '-p' '200').
	aRunner
		answer: 'Thu Dec  3 02:30:00 2026'
		toArguments: #('-o' 'lstart=' '-p' '300').
	theTree := aRunner
			treeOf: (GtLProcessIdentity pid: 100 startTime: 'Thu Dec  3 01:00:00 2026').
	self
		assert: (theTree collect: [ :each | each pid -> each startTime ]) asArray
		equals: {100 -> 'Thu Dec  3 01:00:00 2026'.
				200 -> 'Thu Dec  3 01:00:05 2026'.
				300 -> 'Thu Dec  3 01:00:09 2026'}.
	^ theTree
]
