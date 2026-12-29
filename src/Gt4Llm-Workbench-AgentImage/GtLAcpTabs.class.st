"
I am the ACP tabs of an agent image: for each run the ACP session driver drives ({{gtClass:GtLAcpSessionDriver}}), keyed by its launch id, the state of the tab that shows its ACP chat, and the world and space the tab was opened in.

A tab opens only in the world the startup marked with the work session's title ({{gtMethod:GtLAcpTabs>>#markedWorld}}); a world set from outside wins. A tab's state is requested (asked for, not shown yet), opened, failed with the reason, deferred (a start told not to wait for a world: it opens with the next one) or no world (a start waited in vain); the driver reports it as the run's tab ({{gtMethod:GtLAcpSessionDriver>>#stateOf:}}).
- A tab that is shown, or requested in the same world and not opened yet, is not asked for again; one the user closed, or one that failed, is ({{gtMethod:GtLAcpTabs>>#needsATab:in:}}).
- A tab opens in the UI process of its world; a failure there becomes its state ({{gtMethod:GtLAcpTabs>>#open:for:in:}}).
- The world and space of a run are kept only while its run is live ({{gtMethod:GtLAcpTabs>>#forgetAllBut:}}); its state stays for the driver's report.

The driver's processes and the channel's evaluations share my dictionaries without a lock: they only add or remove whole entries.
"
Class {
	#name : 'GtLAcpTabs',
	#superclass : 'Object',
	#instVars : [
		'world',
		'states',
		'worlds',
		'spaces'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'changing' }
GtLAcpTabs >> forget: aLaunchId [
	"The run's world and space; its state stays for the driver's report."

	spaces removeKey: aLaunchId ifAbsent: [ nil ].
	worlds removeKey: aLaunchId ifAbsent: [ nil ]
]

{ #category : 'changing' }
GtLAcpTabs >> forgetAllBut: theLiveLaunchIds [
	"A world or a space is kept only while its run is live."

	(spaces keys , worlds keys) asSet
		do: [ :each | (theLiveLaunchIds includes: each) ifFalse: [ self forget: each ] ]
]

{ #category : 'views' }
GtLAcpTabs >> gtTabsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tabs';
		priority: 10;
		question: 'Which run has an ACP tab, in which state, and is it shown?';
		items: [ self launchIds ];
		column: 'Launch id' text: [ :each | each ];
		column: 'State' text: [ :each | (self stateOf: each) ifNil: [ '' ] ];
		column: 'Shown' text: [ :each | (self isShown: each) printString ];
		column: 'World'
			text: [ :each | (self worldOf: each) ifNil: [ '' ] ifNotNil: [ :aWorld | aWorld title asString ] ];
		send: [ :each | 
			(spaces at: each ifAbsent: [ nil ])
				ifNil: [ (self worldOf: each) ifNil: [ each ] ] ];
		actionUpdateButton
]

{ #category : 'initialization' }
GtLAcpTabs >> initialize [
	super initialize.
	states := Dictionary new.
	worlds := Dictionary new.
	spaces := Dictionary new
]

{ #category : 'testing' }
GtLAcpTabs >> isShown: aLaunchId [
	"In a GT world the tab's space is not opened: its root moves into a tab of the world, and leaves the scene graph when the user closes that tab."

	^ (spaces at: aLaunchId ifAbsent: [ nil ])
		ifNil: [ false ]
		ifNotNil: [ :aSpace | 
			aSpace root isAttachedToSceneGraph
				and: [ aSpace root space ifNil: [ false ] ifNotNil: [ :aShownIn | aShownIn isOpened ] ] ]
]

{ #category : 'accessing' }
GtLAcpTabs >> launchIds [
	^ (states keys , worlds keys , spaces keys) asSet asSortedCollection asArray
]

{ #category : 'changing' }
GtLAcpTabs >> mark: theLaunchIds notOpenedWith: aTabState [
	theLaunchIds
		do: [ :each | 
			(states at: each ifAbsent: [ '' ]) = 'opened'
				ifFalse: [ states at: each put: aTabState ] ]
]

{ #category : 'accessing' }
GtLAcpTabs >> markedWorld [
	"The world the session startup marked with the work session's title (GtLAgentImageEnvironment>>#markWorldsWithRetriesFor:). A world set from outside wins."

	^ world
		ifNil: [ (BlParallelUniverse all flatCollect: [ :each | each spaces ])
				detect: [ :each | each title asString beginsWith: 'GT — ' ]
				ifNone: [ nil ] ]
]

{ #category : 'testing' }
GtLAcpTabs >> needsATab: aLaunchId in: aWorldOrNil [
	"A tab that is shown, or asked for in this world a moment ago, is not asked for again; a closed one is."

	| aState |
	aState := states at: aLaunchId ifAbsent: [ '' ].
	aState = 'opened' ifTrue: [ ^ (self isShown: aLaunchId) not ].
	aState = 'requested'
		ifTrue: [ ^ aWorldOrNil isNil or: [ (self worldOf: aLaunchId) ~~ aWorldOrNil ] ].
	^ true
]

{ #category : 'changing' }
GtLAcpTabs >> noteStartOf: aLaunchId in: aWorldOrNil waited: aDuration [
	"The state of a start's tab before it opens: requested in a world; without one, deferred when the start was told not to wait, else no world."

	states
		at: aLaunchId
		put: (aWorldOrNil
				ifNotNil: [ 'requested' ]
				ifNil: [ aDuration isZero
						ifTrue: [ 'deferred: opens with the next world' ]
						ifFalse: [ 'no world: the ACP tab was not opened' ] ])
]

{ #category : 'changing' }
GtLAcpTabs >> open: aSession for: aLaunchId in: aWorld [
	"The ACP tab, where the worker answers permission requests, in aWorld's UI process. Its outcome is the tab's state."

	| aSpace |
	aWorld ifNil: [ ^ self ].
	aSpace := BlSpace new.
	worlds at: aLaunchId put: aWorld.
	spaces at: aLaunchId put: aSpace.
	aWorld root
		enqueueTask: (BlTaskAction new
				action: [ [ aSpace
						objectInPager: aSession;
						withSceneDriller;
						showFrom: aWorld root.
					states at: aLaunchId put: 'opened' ]
						on: Error
						do: [ :anError | states at: aLaunchId put: 'failed: ' , anError messageText asString ] ])
]

{ #category : 'printing' }
GtLAcpTabs >> printOn: aStream [
	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		print: states size;
		nextPutAll: ' tabs)'
]

{ #category : 'changing' }
GtLAcpTabs >> request: theLaunchIds [
	theLaunchIds do: [ :each | states at: each put: 'requested' ]
]

{ #category : 'accessing' }
GtLAcpTabs >> stateOf: aLaunchId [
	"The state of the run's tab, or nil when none was asked for."

	^ states at: aLaunchId ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLAcpTabs >> waitForMarkedWorldWithin: aDuration [
	| aDeadline |
	aDeadline := DateAndTime now + aDuration.
	[ self markedWorld isNil and: [ DateAndTime now < aDeadline ] ]
		whileTrue: [ (Delay forMilliseconds: 200) wait ].
	^ self markedWorld
]

{ #category : 'accessing' }
GtLAcpTabs >> world: aSpace [
	world := aSpace
]

{ #category : 'accessing' }
GtLAcpTabs >> worldOf: aLaunchId [
	"The world the run's tab was last asked for while the run is live, so a request in flight is not made twice; else nil."

	^ worlds at: aLaunchId ifAbsent: [ nil ]
]
