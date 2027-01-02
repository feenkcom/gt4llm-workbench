"
I set aside the other copies of a continued Claude Code conversation at a change to a run mode that replays the first copy it finds (ACP), as Create does through ACP (DEC-23): they are renamed, never deleted, and the conversation's origin records them ({{gtMethod:GtLClaudeCodeAgentKind>>#setAsideOtherTranscriptsOf:in:}}). I am satisfied when there are no other copies. My undo renames back what I renamed ({{gtClass:GtLRestoreOtherTranscriptsAction}}), so a start that fails before its commit point leaves the copies as they were.
"
Class {
	#name : 'GtLSetAsideOtherTranscriptsAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLSetAsideOtherTranscriptsAction class >> jsonType [
	^ 'session.setAsideTranscripts'
]

{ #category : 'running' }
GtLSetAsideOtherTranscriptsAction >> checkIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	^ (aWorkSession spec agentKind
		otherTranscriptsOf: aWorkSession agent currentConversation
		in: aWorkSession)
		ifEmpty: [ GtLCheckResult
				satisfied: 'no other copy of the conversation is in the Claude folder' ]
		ifNotEmpty: [ :theFiles | 
			GtLCheckResult
				needed: theFiles size printString , ' other copies are in the Claude folder' ]
]

{ #category : 'accessing' }
GtLSetAsideOtherTranscriptsAction >> intent [
	^ 'renames the other copies of the continued conversation in the Claude folder to <id>.superseded-<time>.jsonl, so that the ACP tab replays the copy the agent continues; nothing is deleted'
]

{ #category : 'accessing' }
GtLSetAsideOtherTranscriptsAction >> label [
	^ 'Set aside the other transcripts'
]

{ #category : 'running' }
GtLSetAsideOtherTranscriptsAction >> performIn: aContext [
	| aWorkSession thePairs |
	aWorkSession := self workSessionIn: aContext.
	thePairs := aWorkSession spec agentKind
			setAsideOtherTranscriptsOf: aWorkSession agent currentConversation
			in: aWorkSession.
	aWorkSession writeDescriptor.
	aContext message: thePairs size printString , ' renamed'
]

{ #category : 'undo' }
GtLSetAsideOtherTranscriptsAction >> undoActionIn: aContext [
	"Renames back what I rename: the copies recorded in the conversation's origin after those it holds now."

	^ GtLRestoreOtherTranscriptsAction
		keeping: (self workSessionIn: aContext) agent currentConversation origin setAside size
]
