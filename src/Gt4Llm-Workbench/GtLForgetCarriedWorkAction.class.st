"
I am the undo of {{gtClass:GtLCarryOwnWorkAction}}: I forget the work a Refresh or an Update carried for a new image that does not take the old one's place.

The old image stays and has that work already, so I delete only the carried file and its record in `changes/sent.json`. The startup step that replays the sent files goes only when `changes/sent.json` then records no file, decided when I run, so the carry of another Refresh or Update is still replayed. My check is satisfied when the file is neither recorded nor there, and no replay step is left without a file to replay.
"
Class {
	#name : 'GtLForgetCarriedWorkAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLForgetCarriedWorkAction class >> file: aBasename [
	^ self
		with: (Dictionary new
				at: 'file' put: aBasename;
				yourself)
]

{ #category : 'declaring' }
GtLForgetCarriedWorkAction class >> jsonType [
	^ 'session.forgetCarriedWork'
]

{ #category : 'declaring' }
GtLForgetCarriedWorkAction class >> parameters [
	^ {GtLActionParameter named: #file kind: #string}
]

{ #category : 'running' }
GtLForgetCarriedWorkAction >> checkIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	((GtLSentChanges in: aWorkSession directory) includes: (self at: #file))
		ifTrue: [ ^ GtLCheckResult needed: 'changes/sent.json records ' , (self at: #file) ].
	(aWorkSession directory / 'changes' / (self at: #file)) exists
		ifTrue: [ ^ GtLCheckResult needed: 'changes/' , (self at: #file) , ' is there' ].
	(self removesReplayStepOf: aWorkSession)
		ifTrue: [ ^ GtLCheckResult
				needed: 'the descriptor has the replay step, and changes/sent.json records no file to replay' ].
	^ GtLCheckResult
		satisfied: 'nothing of the carry into ' , (self at: #file) , ' is left'
]

{ #category : 'accessing' }
GtLForgetCarriedWorkAction >> intent [
	^ 'removes changes/' , (self at: #file)
		, ' and its record in changes/sent.json, so the old image does not replay its own work at its next start'
]

{ #category : 'accessing' }
GtLForgetCarriedWorkAction >> label [
	^ 'Forget the carried work'
]

{ #category : 'running' }
GtLForgetCarriedWorkAction >> performIn: aContext [
	"Only my own file and its record go; the replay step goes only when changes/sent.json then records no file, so the carry of another Refresh or Update is still replayed."

	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	(GtLCarriedWork workSession: aWorkSession fileNamed: (self at: #file)) rollBack.
	(self removesReplayStepOf: aWorkSession)
		ifTrue: [ aWorkSession forgetReplayAtStart ].
	aContext message: 'removed changes/' , (self at: #file) , ' and its record'
]

{ #category : 'running' }
GtLForgetCarriedWorkAction >> removesReplayStepOf: aWorkSession [
	"Whether the replay step goes: it is there, and changes/sent.json records no file it would replay. Decided when I run, not when the carry ran, since other carries may have been recorded or forgotten since."

	^ aWorkSession replaysSentChangesAtStart
		and: [ (GtLSentChanges in: aWorkSession directory) entries isEmpty ]
]
