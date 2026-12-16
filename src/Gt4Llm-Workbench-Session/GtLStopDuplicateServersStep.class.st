"
I am a startup step of a session image: I stop the servers the image inherited from the image it was made from, which must not run twice. My failure does not stop the startup.
"
Class {
	#name : 'GtLStopDuplicateServersStep',
	#superclass : 'GtLStartupStep',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLStopDuplicateServersStep class >> jsonType [
	^ 'stopDuplicateServers'
]

{ #category : 'accessing' }
GtLStopDuplicateServersStep >> isFatal [
	^ false
]

{ #category : 'accessing' }
GtLStopDuplicateServersStep >> label [
	^ 'Stop servers that must not run twice'
]

{ #category : 'running' }
GtLStopDuplicateServersStep >> runIn: aStartupRun [
	aStartupRun imageEnvironment stopInheritedServersFor: aStartupRun
]
