"
I am the startup step that stops the MCP servers the agent image inherited from the image it was copied from.

A copied image may still run the MCP server of its origin, which must not run twice next to the work session's own. I am best effort: my failure does not stop the startup.
"
Class {
	#name : 'GtLStopDuplicateServersAction',
	#superclass : 'GtLStartupAction',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLStopDuplicateServersAction class >> jsonType [
	^ 'stopDuplicateServers'
]

{ #category : 'accessing' }
GtLStopDuplicateServersAction >> isFatal [
	^ false
]

{ #category : 'accessing' }
GtLStopDuplicateServersAction >> label [
	^ 'Stop servers that must not run twice'
]

{ #category : 'running' }
GtLStopDuplicateServersAction >> runIn: anAgentImageStartup [
	anAgentImageStartup imageEnvironment stopInheritedServersFor: anAgentImageStartup
]
