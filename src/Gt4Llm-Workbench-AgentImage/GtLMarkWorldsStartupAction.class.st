"
I am the startup step that marks the agent image's worlds with its work session, so that each window shows which work session it belongs to.

With the spec's initial worlds oneMarkedWorld the worlds get the work session's title and colour ({{gtClass:GtLWorldMarking}}); otherwise they are closed. The marking runs in a background process, and I am best effort: my failure does not stop the startup.
"
Class {
	#name : 'GtLMarkWorldsStartupAction',
	#superclass : 'GtLStartupAction',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLMarkWorldsStartupAction class >> jsonType [
	^ 'markWorlds'
]

{ #category : 'accessing' }
GtLMarkWorldsStartupAction >> isFatal [
	^ false
]

{ #category : 'accessing' }
GtLMarkWorldsStartupAction >> label [
	^ 'Mark worlds'
]

{ #category : 'running' }
GtLMarkWorldsStartupAction >> runIn: anAgentImageStartup [
	anAgentImageStartup imageEnvironment markWorldsFor: anAgentImageStartup
]
