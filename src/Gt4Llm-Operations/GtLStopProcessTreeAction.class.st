"
I am the undo that stops a process tree a step owned.

{{gtMethod:GtLStepContext>>#own:}} journals me as the undo of the process it owns, so an interrupted operation's Undo still stops what it started. I identify the process by its pid and start time, never by the pid alone, so a pid the system gave to another process since is never signalled. {{gtMethod:GtLStopProcessTreeAction>>#stopTreeIn:}} takes the tree first, sends TERM to every member and waits for all of them (an undo's wait is not cancelled); then it freezes the survivors with SIGSTOP and KILLs them, and deletes the files the process leaves when it is cut (its leftovers, such as an exit file). My check is satisfied only when no member of the tree lives and no leftover is there. I need the host intent of stopping a tree ({{gtMethod:GtLStopProcessTreeAction class>>#hostIntent}}).
"
Class {
	#name : 'GtLStopProcessTreeAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'accessing' }
GtLStopProcessTreeAction class >> hostIntent [
	^ #terminateTree
]

{ #category : 'declaring' }
GtLStopProcessTreeAction class >> jsonType [
	^ 'process.stopTree'
]

{ #category : 'declaring' }
GtLStopProcessTreeAction class >> parameters [
	"leftovers: the locations of the files the process leaves when it is stopped or cut (the exit file of a long command, a part file), deleted once its tree ended."

	^ {GtLActionParameter named: #pid kind: #integer.
		GtLActionParameter named: #startTime kind: #string.
		GtLActionParameter named: #name kind: #string.
		GtLActionParameter named: #leftovers kind: #json}
]

{ #category : 'instance creation' }
GtLStopProcessTreeAction class >> process: aProcess [
	^ self process: aProcess leaving: #()
]

{ #category : 'instance creation' }
GtLStopProcessTreeAction class >> process: aProcess leaving: theLocations [
	^ self
		with: {#pid -> aProcess pid.
				#startTime -> aProcess startTime.
				#name -> aProcess name.
				#leftovers -> (theLocations collect: [ :each | each asRecord ]) asArray}
				asDictionary
]

{ #category : 'running' }
GtLStopProcessTreeAction >> checkIn: aContext [
	"Satisfied only when no process of the tree lives (the root and its children now, and the members noted when the tree was signalled) and none of its leftovers is there."

	| theLive theLeftovers |
	theLive := self liveTreeIn: aContext.
	theLive isEmpty
		ifFalse: [ ^ GtLCheckResult needed: (self livingText: theLive) ].
	theLeftovers := self leftoversIn: aContext environment.
	theLeftovers
		ifNotEmpty: [ ^ GtLCheckResult
				needed: 'pid ' , (self at: #pid) printString , ' and its tree are gone; it left '
						, (', ' join: (theLeftovers collect: [ :each | each basename ])) ].
	^ GtLCheckResult
		satisfied: 'pid ' , (self at: #pid) printString , ' and its tree are gone'
				, (((self processIn: aContext) isNil
						and: [ (aContext host processWithPid: (self at: #pid)) notNil ])
						ifTrue: [ ': another process has the pid now, never signalled' ]
						ifFalse: [ '' ])
]

{ #category : 'private' }
GtLStopProcessTreeAction >> frozen: theSurvivors in: aContext [
	"STOP for the tree of each survivor until no new member shows (GtLHost>>#freezeTreesOf:): every process left of the tree, none of which can run on, the survivors first. The members are noted, so a later check finds them too."

	| theKnown |
	theKnown := aContext host freezeTreesOf: theSurvivors.
	aContext environment noteProcessTree: theKnown of: self.
	^ theKnown
]

{ #category : 'accessing' }
GtLStopProcessTreeAction >> label [
	^ 'Stop ' , (self at: #name) , ' (pid ' , (self at: #pid) printString , ')'
]

{ #category : 'checking' }
GtLStopProcessTreeAction >> leftoversIn: anEnvironment [
	"My leftovers that are still there, as anEnvironment resolves them."

	^ ((self at: #leftovers) ifNil: [ #() ])
		collect: [ :each | anEnvironment fileAt: (GtLLocation fromRecord: each) ]
		thenSelect: [ :each | anEnvironment host exists: each ]
]

{ #category : 'private' }
GtLStopProcessTreeAction >> liveTreeIn: aContext [
	^ self liveTreeOn: aContext host environment: aContext environment
]

{ #category : 'checking' }
GtLStopProcessTreeAction >> liveTreeOn: aHost environment: anEnvironment [
	"The live members of my tree: the root's tree now, when the root is still the process it owned, and the members noted when it was signalled (confirmed by pid and start time). A process group is never taken by my pid alone: once my root is gone, a group of that id may be another program's (only the step that owns the command stops its group, GtLStepContext>>#stopTheGroupLeftBy:)."

	| theLive aRoot |
	theLive := OrderedCollection new.
	aRoot := aHost processWithPid: (self at: #pid) startTime: (self at: #startTime).
	aRoot ifNotNil: [ theLive addAll: (aHost processTreeOf: aRoot) ].
	(anEnvironment notedProcessTreeOf: self)
		do: [ :each | 
			(theLive anySatisfy: [ :aLive | aLive pid = each pid ])
				ifFalse: [ (aHost processWithPid: each pid startTime: each startTime)
						ifNotNil: [ :aProcess | theLive add: aProcess ] ] ].
	^ theLive
]

{ #category : 'private' }
GtLStopProcessTreeAction >> livingText: theProcesses [
	^ theProcesses size = 1
		ifTrue: [ 'pid ' , theProcesses first pid printString , ' is alive' ]
		ifFalse: [ theProcesses size printString , ' processes of the tree of pid ' , (self at: #pid) printString , ' are alive' ]
]

{ #category : 'running' }
GtLStopProcessTreeAction >> performIn: aContext [
	"The tree is stopped first (stopTreeIn:), then its leftovers are deleted: a stopped command writes its exit file as it ends."

	| aText theLeftovers |
	aText := self stopTreeIn: aContext.
	theLeftovers := self leftoversIn: aContext environment.
	theLeftovers do: [ :each | aContext host deleteTree: each ].
	aContext
		message: (theLeftovers
				ifEmpty: [ aText ]
				ifNotEmpty: [ aText , '; deleted '
						, (', ' join: (theLeftovers collect: [ :each | each basename ])) ])
]

{ #category : 'accessing' }
GtLStopProcessTreeAction >> pid [
	^ self at: #pid
]

{ #category : 'private' }
GtLStopProcessTreeAction >> processIn: aContext [
	"Only a confirmed identity is signalled: a pid the OS gave to another process since is left alone."

	^ aContext host
		processWithPid: (self at: #pid)
		startTime: (self at: #startTime)
]

{ #category : 'accessing' }
GtLStopProcessTreeAction >> startTime [
	^ self at: #startTime
]

{ #category : 'running' }
GtLStopProcessTreeAction >> stopTreeIn: aContext [
	"The tree is taken first, TERM goes to every member, the wait is for all of them, and the survivors are stopped with every member they have now (frozen:in:) and then KILLed by identity, root first: a child that ignores TERM outlives its root, and a member that ignores TERM cannot start a new child that outlives the KILLs. Answers what it did."

	| theTree theSurvivors |
	theTree := self liveTreeIn: aContext.
	theTree isEmpty ifTrue: [ ^ 'it was gone already' ].
	aContext environment noteProcessTree: theTree of: self.
	theTree reverseDo: [ :each | aContext host signal: 'TERM' treeOf: each ].
	(aContext
		waitFor: (self livingText: theTree) , ' until they end'
		until: [ theTree noneSatisfy: [ :each | aContext host isAlive: each ] ]
		timeout: aContext environment terminateTimeout)
		ifTrue: [ aContext environment forgetProcessTreeOf: self.
			^ 'ended after TERM' ].
	theSurvivors := self
			frozen: (theTree select: [ :each | aContext host isAlive: each ])
			in: aContext.
	theSurvivors do: [ :each | aContext host kill: each ].
	aContext environment forgetProcessTreeOf: self.
	^ 'KILLed '
		, (', ' join: (theSurvivors collect: [ :each | 'pid ' , each pid printString ]))
		, ' after the timeout'
]

{ #category : 'testing' }
GtLStopProcessTreeAction >> stopsProcessTree [
	^ true
]
