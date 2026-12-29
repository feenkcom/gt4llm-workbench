"
I test how the stop of a process tree leaves no process behind, and how a tree is read from one process listing.

A stop sends TERM to the whole tree, waits for all of it, and KILLs the survivors by identity (pid and start time), so a grandchild that ignores TERM, or a child started on TERM, does not outlive it, and a pid the system gave again is never signalled. Most examples use fake processes services ({{gtClass:GtLFakeWorkbenchProcesses}}, {{gtClass:GtLListingProcesses}}, which plays ps listings that change between two calls); one runs real `/bin/sh` processes on the host. They cover:
- a grandchild that ignores TERM is KILLed by identity, with real processes ({{gtMethod:GtLWorkbenchTreeStopExamples>>#termIgnoringGrandchildIsKilledByIdentity}})
- a root that starts a new child on each TERM leaves none ({{gtMethod:GtLWorkbenchTreeStopExamples>>#aStopKillsAChildStartedOnTermAfterItsSnapshot}})
- a cancel of an operation snapshots the trees it owns before its TERM ({{gtMethod:GtLOwnedProcesses>>#termAll}}), so its later stop KILLs an orphaned grandchild
- a tree or a process group is read from one listing of pid, parent or group and start time ({{gtMethod:GtLWorkbenchTreeStopExamples>>#treeMemberIsNamedByTheStartTimeOfItsListing}})
- a signal to an ended root never reaches the process that reused its pid ({{gtMethod:GtLWorkbenchTreeStopExamples>>#aSignalToAnEndedRootNeverReachesTheProcessThatReusedItsPid}})
"
Class {
	#name : 'GtLWorkbenchTreeStopExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> aProcessGroupIsReadFromOneListingOfPidGroupAndStartTime [
	"The members of a process group are read from one ps listing of pid, process group id and start time. The wrapper 100 died while its cp 101 copies on in its group. Pid 300 was given again to another process, so the group 300 of the listing is that process's. This image is in group 700, whose leader is gone. Only the cp is listed."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a process group is read from one listing of pid, process group id and start time: none when another process has the pid of its leader, none for the group of this image'>
	| aProcessService |
	aProcessService := GtLListingProcesses new.
	aProcessService
		answer: '  101   100 Thu Dec  3 01:00:01 2026
  102   102 Thu Dec  3 01:00:02 2026
  300   300 Thu Dec  3 02:30:00 2026
  301   300 Thu Dec  3 02:30:01 2026
  ' , aProcessService currentProcessId printString
				, '   700 Thu Dec  3 00:00:00 2026
  701   700 Thu Dec  3 00:00:01 2026'
		toArguments: #('-A' '-o' 'pid=,pgid=,lstart=').
	self
		assert: ((aProcessService
				groupMembersOf: (GtLProcessIdentity pid: 100 startTime: 'Thu Dec  3 01:00:00 2026'))
				collect: [ :each | each pid -> each startTime ]) asArray
		equals: {101 -> 'Thu Dec  3 01:00:01 2026'}.
	self
		assert: (aProcessService
				groupMembersOf: (GtLProcessIdentity pid: 300 startTime: 'Thu Dec  3 01:00:09 2026'))
				isEmpty.
	self
		assert: (aProcessService
				groupMembersOf: (GtLProcessIdentity pid: 700 startTime: 'Wed Dec  2 23:00:00 2026'))
				isEmpty.
	^ aProcessService
]

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> aSignalToAnEndedRootNeverReachesTheProcessThatReusedItsPid [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 the fake processes signal a tree by identity, as the real service does: once a root ended and the OS gave its pid to another process, a TERM to the old identity reaches nothing, and the tree of the old identity is empty'>
	| theProcesses anIdentity aReused |
	theProcesses := GtLFakeWorkbenchProcesses new.
	anIdentity := theProcesses
			basicSpawnDetached: (GtLCommand executable: '/bin/sleep' arguments: #('100')).
	aReused := theProcesses reusePid: anIdentity pid.
	theProcesses basicSignal: 'TERM' treeOf: anIdentity.
	self assert: (theProcesses processes includesKey: anIdentity pid).
	self assert: (theProcesses treeOf: anIdentity) isEmpty.
	self assert: (theProcesses isAlive: anIdentity) not.
	^ aReused
]

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> aStopKillsAChildStartedOnTermAfterItsSnapshot [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/client-6.6 the stop of a process tree stops the survivors of TERM with every member they have now before it KILLs them, root first: a root that ignores TERM and starts a new child on each TERM leaves no process behind'>
	| aProcessService aRoot theChildren aResult |
	aProcessService := GtLWorkbenchExamples new memoryWorkbench system host
			processes.
	aRoot := aProcessService newProcess: #long command: nil.
	aRoot beHanging.
	theChildren := OrderedCollection new.
	aProcessService
		whenTermReaches: aRoot
		do: [ theChildren
				add: ((aProcessService newChildOf: aRoot kind: #other)
						beHanging;
						yourself) ].
	aResult := aProcessService
			terminate: aRoot identity
			poller: (GtLConditionPoller new pollInterval: 2 milliSeconds)
			timeout: 50 milliSeconds.
	self assert: aResult equals: #killed.
	self assert: theChildren size equals: 1.
	self assert: (aProcessService processes includesKey: aRoot pid) not.
	self
		assert: (theChildren
				noneSatisfy: [ :each | aProcessService processes includesKey: each pid ])
		description: [ 'the child started on TERM outlived the stop' ].
	self assert: aRoot signals first equals: 'TERM'.
	self assert: aRoot signals last equals: 'KILL'.
	self assert: theChildren first signals asArray equals: #('STOP' 'KILL').
	^ theChildren
]

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> cancelStopsAnOrphanedGrandchildThatIgnoresTerm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/client-6.6 a cancel snapshots the trees of the processes the operation owns (a step''s long command, a GtLHostProcess) before its TERM and owns their members, so the operation''s stop KILLs a grandchild that ignored TERM and was orphaned when its parent died'>
	| aWorkbench aProcessService aWorkSession anOperation aRoot aChild aGrandchild |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := GtLWorkbenchAgentImageSourceExamples new
			stoppedCopyIn: aWorkbench.
	aProcessService := aWorkbench system host processes.
	aRoot := aProcessService newProcess: #long command: nil.
	aChild := aProcessService newChildOf: aRoot kind: #other.
	aGrandchild := aProcessService newChildOf: aChild kind: #other.
	aGrandchild beHanging.
	anOperation := GtLWorkSessionOperation
			kindKey: #refreshImage
			workSession: aWorkSession.
	anOperation ownedProcesses
		own: (GtLHostProcess
				identity: aRoot identity
				name: 'ditto'
				host: aWorkbench system host).
	anOperation cancel.
	self assert: anOperation problems isEmpty.
	self assert: (aProcessService processes includesKey: aRoot pid) not.
	self assert: (aProcessService processes includesKey: aChild pid) not.
	self assert: (aProcessService processes includesKey: aGrandchild pid).
	anOperation stopOwnedProcesses.
	self assert: (aProcessService processes includesKey: aGrandchild pid) not.
	self assert: aGrandchild signals last equals: 'KILL'.
	self assert: anOperation ownedProcesses processes isEmpty.
	^ aGrandchild signals
]

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> termIgnoringGrandchildIsKilledByIdentity [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/rule-10 terminate snapshots the process tree, sends TERM to all of it, waits until all of it is gone and KILLs the survivors by identity; a grandchild that ignores TERM does not outlive the stop'>
	| aProcessService aDirectory anIdentity theTree anOutcome |
	aProcessService := GtLHost current processes.
	aDirectory := (FileLocator temp / ('gtl-tree-' , UUID new asString36))
			ensureCreateDirectory.
	theTree := #().
	[ anIdentity := aProcessService
			startLong: (GtLCommand
					executable: '/bin/sh'
					arguments: #('-c' '/bin/sh -c ''trap "" TERM; /bin/sleep 63; /bin/echo done'' & /bin/sleep 62'))
			exitCodeFile: aDirectory / 'tree.exit'.
	(GtLConditionPoller new
		pollInterval: 20 milliSeconds;
		waitUntil: [ (aProcessService
					descendantsOf: anIdentity pid
					in: aProcessService processListing) size >= 4 ]
			timeout: 3 seconds)
		ifFalse: [ self error: 'the shells did not start their sleeps' ].
	theTree := aProcessService treeOf: anIdentity.
	anOutcome := aProcessService
			terminate: anIdentity
			poller: (GtLConditionPoller new
					pollInterval: 20 milliSeconds;
					yourself)
			timeout: 1 second.
	self assert: anOutcome equals: #killed.
	self
		assert: (GtLConditionPoller new
				pollInterval: 20 milliSeconds;
				waitUntil: [ theTree noneSatisfy: [ :each | each isAliveIn: aProcessService ] ]
					timeout: 2 seconds) ]
		ensure: [ theTree reverseDo: [ :each | aProcessService signal: 'KILL' identity: each ].
			aDirectory ensureDeleteAll ].
	^ theTree
]

{ #category : 'examples' }
GtLWorkbenchTreeStopExamples >> treeMemberIsNamedByTheStartTimeOfItsListing [
	"The tree is read from one listing of pid, ppid and start time. Here pid 300 ended and the OS gave it again before a second ps could ask for its start time: the member is still named by the start time it had in the listing, so the new process that has its pid is never signalled for it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 pid, ppid and start time in one listing'>
	| aProcessService theTree |
	aProcessService := GtLListingProcesses new.
	aProcessService
		answer: '  100     1 Thu Dec  3 01:00:00 2026
  200   100 Thu Dec  3 01:00:05 2026
  300   200 Thu Dec  3 01:00:09 2026
  400     1 Thu Dec  3 01:00:20 2026'
		toArguments: #('-A' '-o' 'pid=,ppid=,lstart=').
	aProcessService
		answer: 'Thu Dec  3 01:00:00 2026'
		toArguments: #('-o' 'lstart=' '-p' '100').
	aProcessService
		answer: 'Thu Dec  3 01:00:05 2026'
		toArguments: #('-o' 'lstart=' '-p' '200').
	aProcessService
		answer: 'Thu Dec  3 02:30:00 2026'
		toArguments: #('-o' 'lstart=' '-p' '300').
	theTree := aProcessService
			treeOf: (GtLProcessIdentity pid: 100 startTime: 'Thu Dec  3 01:00:00 2026').
	self
		assert: (theTree collect: [ :each | each pid -> each startTime ]) asArray
		equals: {100 -> 'Thu Dec  3 01:00:00 2026'.
				200 -> 'Thu Dec  3 01:00:05 2026'.
				300 -> 'Thu Dec  3 01:00:09 2026'}.
	^ theTree
]
