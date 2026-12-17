"
I apply, once, the Epicea changes files the manager recorded for this session image in changes/sent.json: the session's own work it carried into a new image (Refresh, Update) or kept when the image quit without saving. I write a per-entry report for each file and then record the image's Epicea baseline past them, so that the session's own work does not count them twice. Best effort: a failing entry is in the report, the startup goes on.
"
Class {
	#name : 'GtLApplySentChangesStep',
	#superclass : 'GtLStartupStep',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLApplySentChangesStep class >> jsonType [
	^ 'applySentChanges'
]

{ #category : 'actions' }
GtLApplySentChangesStep class >> recordBaselineOf: aStartupRun with: anEpiceaLogAccess [
	"The Epicea baseline of this VM session: the image's Epicea head after the bootstrap and the replay, in changes/baselines/."

	| aHead |
	aHead := [ GtLEpiceaLogAccess
			stringFromReference: anEpiceaLogAccess baselineReference ]
			on: Error
			do: [ :anError | ^ self ].
	(GtLEpiceaBaseline
		vmSessionId: aStartupRun vmSessionId
		head: aHead
		at: DateAndTime now) writeIn: aStartupRun sessionDirectory
]

{ #category : 'testing' }
GtLApplySentChangesStep >> appliesSentChanges [
	^ true
]

{ #category : 'running' }
GtLApplySentChangesStep >> apply: aChangesFile in: aStartupRun with: anEpiceaLogAccess held: aHeldChanges [
	(aChangesFile isAppliedIn: aStartupRun vmSessionId) ifTrue: [ ^ self ].
	(aHeldChanges holds: aChangesFile)
		ifTrue: [ ^ aStartupRun log: 'held by the saved image: ' , aChangesFile file basename ].
	aStartupRun
		log: 'replayed ' , aChangesFile file basename , ': '
				, (aChangesFile applyWith: anEpiceaLogAccess vmSession: aStartupRun vmSessionId)
						summary.
	aHeldChanges hold: aChangesFile
]

{ #category : 'accessing' }
GtLApplySentChangesStep >> isFatal [
	^ false
]

{ #category : 'accessing' }
GtLApplySentChangesStep >> label [
	^ 'Replay the session''s own work'
]

{ #category : 'running' }
GtLApplySentChangesStep >> runIn: aStartupRun [
	"Every start applies the sent files this image does not hold yet, in the order of changes/sent.json, with a report per VM session. An image saved at its stop holds the files it applied; a killed or never saved image holds none and applies them again. Then the Epicea baseline of this VM session is recorded: the session's own work begins after it."

	| anAccess aHeld |
	anAccess := aStartupRun imageEnvironment epiceaLogAccess.
	aHeld := aStartupRun imageEnvironment heldChanges.
	(GtLSentChanges in: aStartupRun sessionDirectory) files
		do: [ :each | 
			self
				apply: each
				in: aStartupRun
				with: anAccess
				held: aHeld ].
	self class recordBaselineOf: aStartupRun with: anAccess
]
