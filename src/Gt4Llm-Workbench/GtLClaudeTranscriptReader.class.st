"
I read a Claude Code transcript (projects/<slug>/<id>.jsonl): each record goes to GtLAgentActivity>>#consume:, which knows Claude Code's user, assistant and tool records.
"
Class {
	#name : 'GtLClaudeTranscriptReader',
	#superclass : 'GtLAgentTranscriptReader',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'reading' }
GtLClaudeTranscriptReader >> consumeRecord: aDictionary into: anActivity [
	anActivity consume: aDictionary
]
