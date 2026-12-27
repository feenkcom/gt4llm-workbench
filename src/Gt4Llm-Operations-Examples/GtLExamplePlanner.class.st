"
I am the planner of the examples: I turn a request dictionary into a plan of example actions, with no facts and no gate of my own.

My kind is example. {{gtMethod:GtLExamplePlanner>>#addStepsTo:for:from:}} reads the request's keys: gate (wait at a gate first), settings (one {{gtClass:GtLExampleSettingAction}} per triple of key, from and to), spawn (a {{gtClass:GtLExampleSpawnAction}}), spawnWhenOpen (a spawn only when a gate is open), gateAfter (wait at a gate after the settings), failUntilOpen (fail until a gate opens, then a satisfied step) and fail (fail at the end). With holdGateUntil my refusal check, which runs outside the runner's lock, waits until that gate opens (at most 3 s), so an example can hold a submit in the planner's gate ({{gtMethod:GtLExamplePlanner>>#refusalOf:from:}}).

{{gtMethod:GtLOperationExampleFixtures>>#environment}} registers me, and {{gtMethod:GtLOperationExampleFixtures>>#plan:on:}} and {{gtMethod:GtLOperationExampleFixtures>>#planOn:with:}} make plans of my kind. The example classes here, the invariant checker and the examples of a consumer use me.
"
Class {
	#name : 'GtLExamplePlanner',
	#superclass : 'GtLPlanner',
	#classVars : [
		'Held'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'holding' }
GtLExamplePlanner class >> isHeld: aGate [
	^ (Held ifNil: [ #() ]) includes: aGate
]

{ #category : 'holding' }
GtLExamplePlanner class >> noteHeld: aGate [
	(Held ifNil: [ Held := Set new ]) add: aGate
]

{ #category : 'planning' }
GtLExamplePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	(aRequest isDictionary and: [ aRequest includesKey: 'gate' ])
		ifTrue: [ aPlan add: (GtLExampleGateAction gate: (aRequest at: 'gate')) ].
	(aRequest isDictionary and: [ aRequest includesKey: 'settings' ])
		ifTrue: [ (aRequest at: 'settings')
				do: [ :each | 
					aPlan
						add: (GtLExampleSettingAction
								in: (aRequest at: 'installation' ifAbsent: [ 'gt-1' ])
								key: (each at: 1)
								from: (each at: 2)
								to: (each at: 3)) ] ].
	(aRequest isDictionary and: [ aRequest includesKey: 'spawn' ])
		ifTrue: [ aPlan add: (GtLExampleSpawnAction name: ((aRequest at: 'spawn') at: 1) pollsAfterTerm: ((aRequest at: 'spawn') at: 2)) ].
	(aRequest isDictionary and: [ aRequest includesKey: 'spawnWhenOpen' ])
		ifTrue: [ | aSpawn |
			aSpawn := aRequest at: 'spawnWhenOpen'.
			(GtLExampleGateAction isOpen: (aSpawn at: 1))
				ifTrue: [ aPlan add: (GtLExampleSpawnAction name: (aSpawn at: 2) pollsAfterTerm: (aSpawn at: 3)) ] ].
	(aRequest isDictionary and: [ aRequest includesKey: 'gateAfter' ])
		ifTrue: [ aPlan add: (GtLExampleGateAction gate: (aRequest at: 'gateAfter')) ].
	(aRequest isDictionary and: [ aRequest includesKey: 'failUntilOpen' ])
		ifTrue: [ aPlan
				add: ((GtLExampleGateAction isOpen: (aRequest at: 'failUntilOpen'))
						ifTrue: [ GtLExampleSatisfiedAction new ]
						ifFalse: [ GtLExampleFailAction reason: 'the gate ' , (aRequest at: 'failUntilOpen') , ' is closed' ]) ].
	(aRequest isDictionary and: [ aRequest includesKey: 'fail' ])
		ifTrue: [ aPlan add: (GtLExampleFailAction reason: (aRequest at: 'fail')) ]
]

{ #category : 'accessing' }
GtLExamplePlanner >> kindKey [
	^ 'example'
]

{ #category : 'planning' }
GtLExamplePlanner >> refusalOf: aRequest from: aFacts [
	"An example can hold the planner's gate (outside the runner's lock) until a gate opens."

	(aRequest isDictionary and: [ aRequest includesKey: 'holdGateUntil' ])
		ifTrue: [ | aDeadline |
			self class noteHeld: (aRequest at: 'holdGateUntil').
			aDeadline := Time millisecondClockValue + 3000.
			[ (GtLExampleGateAction isOpen: (aRequest at: 'holdGateUntil')) or: [ Time millisecondClockValue > aDeadline ] ]
				whileFalse: [ (Delay forMilliseconds: 2) wait ] ].
	^ nil
]
