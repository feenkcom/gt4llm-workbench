"
I am the OS processes one operation owns: the trees its steps started (an installer, a download, an agent image before its commit point), and the one place the rules of owned processes are written.

An operation has one of me ({{gtMethod:GtLOperation>>#ownedProcesses}}); my list is guarded by a mutex. A step owns a process through its operation ({{gtMethod:GtLStepContext>>#own:leaving:}}), which journals the undo that stops its tree ({{gtClass:GtLStopProcessTreeAction}}: by pid and start time, so a pid the OS gave to another process is never signalled; it KILLs what is left after TERM and deletes the files the process leaves). A process that ended by itself, or that its step hands over, is released ({{gtMethod:GtLOwnedProcesses>>#disown:}}); at a commit point all are handed over ({{gtMethod:GtLOwnedProcesses>>#handOverAll}}), so a later failure leaves them running.

How they stop:
- a cancel, a lost lease or a terminate TERMs every tree at once ({{gtMethod:GtLOwnedProcesses>>#termAll}}), and the members of each tree become mine too, since a grandchild that ignores TERM is orphaned when its parent dies;
- the undo stops each tree for good;
- an operation that did not end done stops what it still owns at its end ({{gtMethod:GtLOwnedProcesses>>#stopRemaining}}); a stop that fails is a problem of the operation and never skips its other end actions, and a process that survives stays mine, one of my survivors ({{gtMethod:GtLOwnedProcesses>>#survivors}}), which a work session notes until it is gone;
- after an image start the processes of the previous VM session are left as they are ({{gtMethod:GtLOwnedProcesses>>#keep}}).
"
Class {
	#name : 'GtLOwnedProcesses',
	#superclass : 'Object',
	#instVars : [
		'operation',
		'processes',
		'keeps',
		'mutex',
		'survivors'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLOwnedProcesses class >> operation: anOperation [
	^ self new setOperation: anOperation
]

{ #category : 'owning' }
GtLOwnedProcesses >> disown: aProcess [
	"aProcess ended by itself, or its step handed it over: no longer mine."

	mutex critical: [ processes remove: aProcess ifAbsent: [ nil ] ]
]

{ #category : 'views' }
GtLOwnedProcesses >> gtProcessesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Processes';
		priority: 5;
		question: 'Which OS processes does the operation own now, and which were still alive after its end stopped them?';
		items: [ (self processes collect: [ :each | 'owned' -> each ])
				, (self survivors collect: [ :each | 'survived the stop' -> each ]) ];
		column: 'How'
			text: [ :each | each key ]
			width: 120;
		column: 'Process' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'owning' }
GtLOwnedProcesses >> handOverAll [
	"A commit point: what I own is no longer the operation's, so a later failure or cancel leaves it running (an agent image its work session holds from then on)."

	mutex critical: [ processes removeAll ]
]

{ #category : 'owning' }
GtLOwnedProcesses >> keep [
	"After an image start: the processes of the previous VM session are left as they are, never signalled (termAll, stopRemaining do nothing)."

	keeps := true
]

{ #category : 'owning' }
GtLOwnedProcesses >> own: aProcess [
	mutex critical: [ processes add: aProcess ].
	^ aProcess
]

{ #category : 'testing' }
GtLOwnedProcesses >> owns: aProcess [
	| anIdentity |
	anIdentity := aProcess asProcessIdentity.
	^ self processes
		anySatisfy: [ :each | each asProcessIdentity isSameProcessAs: anIdentity ]
]

{ #category : 'printing' }
GtLOwnedProcesses >> printOn: aStream [
	aStream
		print: self processes size;
		nextPutAll: ' owned processes'
]

{ #category : 'accessing' }
GtLOwnedProcesses >> processes [
	"A copy: steps own and release while a cancel or the end goes through them."

	^ mutex critical: [ processes copy ]
]

{ #category : 'initialization' }
GtLOwnedProcesses >> setOperation: anOperation [
	operation := anOperation.
	processes := OrderedCollection new.
	mutex := Mutex new.
	keeps := false
]

{ #category : 'stopping' }
GtLOwnedProcesses >> stop: aProcess in: anEnvironment [
	"TERM, then KILL after the terminate timeout, by identity; answers whether aProcess is gone. A failure to stop it or to read whether it lives is a problem of the operation, and aProcess stays mine."

	^ [ anEnvironment host processes
		terminate: aProcess asProcessIdentity
		poller: anEnvironment poller
		timeout: anEnvironment terminateTimeout.
	(anEnvironment host isAlive: aProcess) not ]
		on: Error
		do: [ :anError | 
			operation
				noteProblem: 'could not stop ' , aProcess printString , ': '
						, (operation textOfError: anError).
			anError return: false ]
]

{ #category : 'ending' }
GtLOwnedProcesses >> stopRemaining [
	"The end of an operation that did not end done: what I still own after its undo (an orphaned grandchild, a process whose undo was not run) is stopped. One that survives stays mine, is one of my survivors and a problem of the operation."

	| anEnvironment |
	keeps ifTrue: [ ^ self ].
	anEnvironment := operation environment.
	self processes
		do: [ :each | (self stop: each in: anEnvironment) ifTrue: [ self disown: each ] ].
	survivors := self processes asArray.
	survivors
		ifNotEmpty: [ operation
				noteProblem: 'owned processes still alive: '
						, (', ' join: (survivors collect: [ :each | each printString ])) ]
]

{ #category : 'accessing' }
GtLOwnedProcesses >> survivors [
	"The processes that were still alive after my operation's end stopped them."

	^ survivors ifNil: [ #() ]
]

{ #category : 'stopping' }
GtLOwnedProcesses >> termAll [
	"A cancel, a lost lease or a terminate: TERM to every tree now, fire and forget; the undo, or stopRemaining at the end, waits and KILLs. The tree of each is noted first in the environment (the undo still finds a member once its root is gone) and its members are owned by identity, so a grandchild that ignores TERM and is orphaned when its parent dies is still stopped at the end."

	| anEnvironment aHost |
	keeps ifTrue: [ ^ self ].
	anEnvironment := operation environment.
	aHost := anEnvironment host.
	self processes
		do: [ :each | 
			[ | theTree |
			theTree := aHost processTreeOf: each.
			anEnvironment noteProcessTree: theTree of: each.
			theTree
				do: [ :aMember | (self owns: aMember) ifFalse: [ self own: aMember ] ].
			aHost signal: 'TERM' treeOf: each ]
				on: Error
				do: [ :anError | 
					operation
						noteProblem: 'could not signal ' , each printString , ': ' , (operation textOfError: anError).
					anError return: nil ] ]
]
