"
I am an example agent kind: a /bin/sh script that writes a Claude-format JSONL transcript and a Stop hook record, so the whole agent path (wrapper, pid file, hooks, activity) runs end to end without a real agent.
"
Class {
	#name : 'GtLScriptAgentKind',
	#superclass : 'GtLAgentKind',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLScriptAgentKind class >> jsonType [
	^ 'script'
]

{ #category : 'activity' }
GtLScriptAgentKind >> activityReaderFor: aConversation [
	"The script agent writes its transcript in Claude Code's JSONL format."

	^ GtLClaudeTranscriptReader on: aConversation transcriptFile
]

{ #category : 'launching' }
GtLScriptAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession resume: aBoolean [
	^ ' '
		join: ({self executable.
				(aWorkSession agentFolder directory / 'script-agent.sh') fullName.
				aConversation transcriptFile fullName.
				(aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md') fullName.
				aWorkSession workbench layout registryDirectory fullName}
				collect: [ :each | GtLCommand shellQuoted: each ])
]

{ #category : 'configuration' }
GtLScriptAgentKind >> configurationContributionsIn: aContext [
	^ {GtLAgentFileContribution
			path: 'script-agent.sh'
			contents: self scriptContents
			from: self label}
]

{ #category : 'accessing' }
GtLScriptAgentKind >> defaultExecutable [
	^ '/bin/sh'
]

{ #category : 'accessing' }
GtLScriptAgentKind >> label [
	^ 'Script agent (example)'
]

{ #category : 'configuration' }
GtLScriptAgentKind >> scriptContents [
	^ '#!/bin/sh
t="$1"; p="$(cat "$2")"; r="$3"
mkdir -p "$(dirname "$t")" "$r"
now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
printf ''{"type":"user","timestamp":"%s","message":{"role":"user","content":"%s"}}\n'' "$now" "$p" >> "$t"
printf ''{"type":"assistant","timestamp":"%s","message":{"id":"msg-%s","model":"script-agent","role":"assistant","content":[{"type":"text","text":"READY"}],"usage":{"input_tokens":10,"cache_creation_input_tokens":5,"cache_read_input_tokens":100,"output_tokens":2}}}\n'' "$now" "$GTL_WORKBENCH_LAUNCH_ID" >> "$t"
printf ''{"hook_event_name":"Stop"}'' > "$r/$GTL_WORKBENCH_LAUNCH_ID.stop.$(date +%s)-$$.json"
sleep 3
printf ''{"hook_event_name":"SessionEnd","reason":"exit"}'' > "$r/$GTL_WORKBENCH_LAUNCH_ID.sessionend.$(date +%s)-$$.json"
'
]

{ #category : 'data locations' }
GtLScriptAgentKind >> transcriptFileFor: aConversationId in: aWorkSession [
	^ aWorkSession agentFolder directory / 'transcripts'
		/ (aConversationId , '.jsonl')
]
