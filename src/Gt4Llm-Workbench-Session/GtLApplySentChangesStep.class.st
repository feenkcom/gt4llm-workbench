"
I apply, once, the Epicea changes the manager sent to this session image (changes/*.ombu without a report), write a per-entry report for each file, and move the image's Epicea baseline (the status file's epiceaHead) past them, so that gathering this image's own changes does not bring them back. Best effort: a failing entry is in the report, the startup goes on.
"
Class {
	#name : 'GtLApplySentChangesStep',
	#superclass : 'GtLStartupStep',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'image side' }
GtLApplySentChangesStep class >> applyFile: aPathString [
	"Evaluated in a running session image through the control channel (sync): applies the file once in this VM session, holds it for a save at stop, and answers the report's summary. The baseline stays where it is: the session's earlier work stays gatherable; the report names the entries this apply logged."

	| aFile anId aSummary |
	aFile := GtLEpiceaChangesFile on: aPathString asFileReference.
	anId := GtLEpiceaChangesFile currentVmSessionId.
	(aFile isAppliedIn: anId) ifTrue: [ ^ 'already applied' ].
	aSummary := (aFile applyWith: GtLEpiceaLogAccess new vmSession: anId) summary.
	GtLHeldChanges current hold: aFile.
	^ aSummary
]

{ #category : 'persistence' }
GtLApplySentChangesStep class >> jsonType [
	^ 'applySentChanges'
]

{ #category : 'actions' }
GtLApplySentChangesStep class >> recordBaselineOf: aStartupRun with: anEpiceaLogAccess [
	"The gather baseline of this VM session: the image's Epicea head after the bootstrap and the replay, in the status file and in changes/baselines/."

	| aHead |
	aHead := [ GtLEpiceaLogAccess
			stringFromReference: anEpiceaLogAccess baselineReference ]
			on: Error
			do: [ :anError | ^ self ].
	aStartupRun status epiceaHead: aHead.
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
	^ 'Apply sent changes'
]

{ #category : 'running' }
GtLApplySentChangesStep >> runIn: aStartupRun [
	"Every start applies the sent files this image does not hold yet, in the order of changes/sent.json, with a report per VM session. An image saved at its stop holds the files it applied; a killed or never saved image holds none and applies them again. Then the gather baseline of this VM session is recorded: the work of the session begins after it."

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
