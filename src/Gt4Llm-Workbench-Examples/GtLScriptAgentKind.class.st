"
I am an agent kind for examples that is not a real agent: a `/bin/sh` script that writes a transcript in Claude Code's format and the records of its hooks.

I am a {{gtClass:GtLAgentKind}}:
- my configuration puts the script into the agent folder ({{gtMethod:GtLScriptAgentKind>>#configurationContributionsIn:}}, scriptContents);
- my command line runs it with the transcript file, the prompt file and the folder of hook records ({{gtMethod:GtLScriptAgentKind>>#commandLineFor:conversation:in:continuing:}});
- my transcript is read as Claude Code's ({{gtMethod:GtLScriptAgentKind>>#entryReaderFor:}}). The script writes the prompt and a short answer, a Stop record, and three seconds later a SessionEnd record. So the whole agent path (wrapper, pid file, hooks, activity) runs end to end with no agent installed: {{gtMethod:GtLWorkbenchLiveExamples>>#scriptAgentEndToEnd}} runs it for real.

Most other users take me as an agent kind that is not Claude Code: {{gtClass:GtLWorkSessionAgentKindExamples}}, {{gtClass:GtLWorkbenchContinueConversationExamples}}, {{gtClass:GtLWorkSessionAgentFormExamples}}, {{gtClass:GtLWorkbenchRenderedConfigurationExamples}}, {{gtClass:GtLWorkbenchWorkerExportExamples}} and {{gtClass:GtLWorkbenchAgentImageConfigurationExamples}}. {{gtClass:GtLExampleWorkbenchAgentKind}} subclasses me.
"
Class {
	#name : 'GtLScriptAgentKind',
	#superclass : 'GtLAgentKind',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLScriptAgentKind class >> jsonType [
	^ 'script'
]

{ #category : 'launching' }
GtLScriptAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	^ ' '
		join: ({self executable.
				(aWorkSession agentFolder directory / 'script-agent.sh') fullName.
				aConversation transcriptFile fullName.
				(aWorkSession promptFileOf: aRun) fullName.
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

{ #category : 'activity' }
GtLScriptAgentKind >> entryReaderFor: aTranscript [
	"The script agent writes its transcript in Claude Code's JSONL format."

	^ GtLSessionEntryReader claudeCodeOn: aTranscript file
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
