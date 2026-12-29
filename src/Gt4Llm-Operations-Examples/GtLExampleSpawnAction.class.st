"
I am an example action that starts a long process, owns it and waits for it to end, as a build or an installer would.

On a fake host the process is fake and ends only some liveness polls after it got TERM ({{gtMethod:GtLExampleSpawnAction class>>#name:pollsAfterTerm:}}), so the examples of cancel, undo and repair see an owned process that a cancel must stop and an undo must wait for. My wait gives up after 10 s. {{gtClass:GtLExamplePlanner}} makes me for a request with spawn; {{gtClass:GtLOperationCancelExamples}}, {{gtClass:GtLOperationUndoExamples}}, {{gtClass:GtLOperationRepairExamples}} and {{gtClass:GtLInvariantChecker}} use me.
"
Class {
	#name : 'GtLExampleSpawnAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleSpawnAction class >> jsonType [
	^ 'example.spawnAndWait'
]

{ #category : 'instance creation' }
GtLExampleSpawnAction class >> name: aName pollsAfterTerm: anInteger [
	^ self with: {#name -> aName. #pollsAfterTerm -> anInteger} asDictionary
]

{ #category : 'declaring' }
GtLExampleSpawnAction class >> parameters [
	^ {GtLActionParameter named: #name kind: #string.
		GtLActionParameter named: #pollsAfterTerm kind: #integer}
]

{ #category : 'accessing' }
GtLExampleSpawnAction >> label [
	^ 'Run ' , (self at: #name)
]

{ #category : 'running' }
GtLExampleSpawnAction >> performIn: aContext [
	| aProcess |
	aProcess := aContext
			own: (aContext spawn: (GtLCommand executable: (self at: #name) arguments: #())).
	aProcess pollsAfterTerm: (self at: #pollsAfterTerm).
	aContext
		waitFor: (self at: #name) , ' to end'
		until: [ (aContext host isAlive: aProcess) not ]
		timeout: 10 seconds
]
