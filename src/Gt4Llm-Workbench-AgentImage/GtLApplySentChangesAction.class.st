"
I am the startup step that replays the session's own work into a new agent image: the Epicea changes files listed in changes/sent.json ({{gtClass:GtLSentChanges}}).

The workbench image lists there the work of the session that a new image must carry: what it carried over at Refresh or Update, or kept when the image stopped without saving it (a stop that could not save, a kill). At every start I apply, in their order, the files the image does not hold yet ({{gtClass:GtLHeldChanges}}), each at most once per VM session and with its report ({{gtClass:GtLChangesApplyReport}}). Then I record the image's Epicea baseline past them ({{gtClass:GtLEpiceaBaseline}}), so that the replayed changes do not count as the session's new own work.

I am best effort: a failing entry is in its file's report and the startup goes on. A baseline that cannot be recorded (an image without an Epicea log) is my row's message in the startup status and a line of the startup's log, since the own work of that VM session then has no baseline.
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
GtLApplySentChangesAction class >> recordBaselineOf: anAgentImageStartup with: anEpiceaLogAccess [
	"The Epicea baseline of this VM session: the image's Epicea head after the bootstrap and the replay, in changes/baselines/. When the head cannot be read (an image without an Epicea log), answers why, also in the startup's log, since this VM session's own work then has no baseline; else nil."

	| aHead |
	aHead := [ GtLEpiceaLogAccess
			stringFromReference: anEpiceaLogAccess baselineReference ]
			on: Error
			do: [ :anError | 
				| aReason |
				aReason := 'no Epicea baseline recorded for VM session '
						, anAgentImageStartup vmSessionId asString , ': ' , anError messageText asString
						, '; the own work of this VM session is read without one'.
				anAgentImageStartup log: aReason.
				^ aReason ].
	(GtLEpiceaBaseline
		vmSessionId: anAgentImageStartup vmSessionId
		head: aHead
		at: DateAndTime now) writeIn: anAgentImageStartup sessionDirectory.
	^ nil
]

{ #category : 'testing' }
GtLApplySentChangesAction >> appliesSentChanges [
	^ true
]

{ #category : 'running' }
GtLApplySentChangesAction >> apply: aChangesFile in: anAgentImageStartup with: anEpiceaLogAccess held: aHeldChanges [
	(aChangesFile isAppliedIn: anAgentImageStartup vmSessionId) ifTrue: [ ^ self ].
	(aHeldChanges holds: aChangesFile)
		ifTrue: [ ^ anAgentImageStartup log: 'held by the saved image: ' , aChangesFile file basename ].
	anAgentImageStartup
		log: 'replayed ' , aChangesFile file basename , ': '
				, (aChangesFile applyWith: anEpiceaLogAccess vmSession: anAgentImageStartup vmSessionId)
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
GtLApplySentChangesAction >> performIn: aContext [
	"A baseline that could not be recorded is the step's message, so the startup status shows it."

	(self runIn: aContext target agentImageStartup)
		ifNotNil: [ :aReason | aContext message: aReason ]
]

{ #category : 'running' }
GtLApplySentChangesAction >> runIn: anAgentImageStartup [
	"Every start applies the sent files this image does not hold yet, in the order of changes/sent.json, with a report per VM session. An image saved at its stop holds the files it applied; a killed or never saved image holds none and applies them again. Then the Epicea baseline of this VM session is recorded: the session's own work begins after it. Answers why no baseline was recorded, or nil."

	| anAccess aHeld |
	anAccess := anAgentImageStartup imageEnvironment epiceaLogAccess.
	aHeld := anAgentImageStartup imageEnvironment heldChanges.
	(GtLSentChanges in: anAgentImageStartup sessionDirectory) files
		do: [ :each | 
			self
				apply: each
				in: anAgentImageStartup
				with: anAccess
				held: aHeld ].
	^ self class recordBaselineOf: anAgentImageStartup with: anAccess
]
