"
I am the startup step that replays the session's own work into a new agent image: the Epicea changes files recorded in changes/sent.json.

The workbench image records there the work of the session that a new image must carry: what it carried over at Refresh or Update, or kept when the image stopped without saving it (a stop that could not save, a kill) ({{gtClass:GtLSentChanges}}). At every start I apply each file the image does not hold yet, once per VM session, with a report per entry, and then record the image's Epicea baseline past them ({{gtClass:GtLEpiceaBaseline}}), so that the session's own work does not count them twice. An image saved after a replay holds its files and does not replay them again. I am best effort: a failing entry is in the report and the startup goes on. A baseline that cannot be recorded (an image without an Epicea log) is my row's message in the startup status and a line of the startup's log, since the own work of that VM session then has no baseline.
"
Class {
	#name : 'GtLApplySentChangesAction',
	#superclass : 'GtLStartupAction',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLApplySentChangesAction class >> jsonType [
	^ 'applySentChanges'
]

{ #category : 'actions' }
GtLApplySentChangesAction class >> recordBaselineOf: aStartupRun with: anEpiceaLogAccess [
	"The Epicea baseline of this VM session: the image's Epicea head after the bootstrap and the replay, in changes/baselines/. When the head cannot be read (an image without an Epicea log), answers why, also in the startup's log, since this VM session's own work then has no baseline; else nil."

	| aHead |
	aHead := [ GtLEpiceaLogAccess
			stringFromReference: anEpiceaLogAccess baselineReference ]
			on: Error
			do: [ :anError | 
				| aReason |
				aReason := 'no Epicea baseline recorded for VM session '
						, aStartupRun vmSessionId asString , ': ' , anError messageText asString
						, '; the own work of this VM session is read without one'.
				aStartupRun log: aReason.
				^ aReason ].
	(GtLEpiceaBaseline
		vmSessionId: aStartupRun vmSessionId
		head: aHead
		at: DateAndTime now) writeIn: aStartupRun sessionDirectory.
	^ nil
]

{ #category : 'testing' }
GtLApplySentChangesAction >> appliesSentChanges [
	^ true
]

{ #category : 'running' }
GtLApplySentChangesAction >> apply: aChangesFile in: aStartupRun with: anEpiceaLogAccess held: aHeldChanges [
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
GtLApplySentChangesAction >> isFatal [
	^ false
]

{ #category : 'accessing' }
GtLApplySentChangesAction >> label [
	^ 'Replay the session''s own work'
]

{ #category : 'running' }
GtLApplySentChangesAction >> performIn: aStep [
	"A baseline that could not be recorded is the step's message, so the startup status shows it."

	(self runIn: aStep target startupRun)
		ifNotNil: [ :aReason | aStep message: aReason ]
]

{ #category : 'running' }
GtLApplySentChangesAction >> runIn: aStartupRun [
	"Every start applies the sent files this image does not hold yet, in the order of changes/sent.json, with a report per VM session. An image saved at its stop holds the files it applied; a killed or never saved image holds none and applies them again. Then the Epicea baseline of this VM session is recorded: the session's own work begins after it. Answers why no baseline was recorded, or nil."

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
	^ self class recordBaselineOf: aStartupRun with: anAccess
]
