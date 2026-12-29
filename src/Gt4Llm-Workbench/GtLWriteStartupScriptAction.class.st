"
I am the step of a start that writes `startup.st`, the script the agent image runs when it starts, right before the image starts.

The script is a {{gtClass:GtLStartupScript}}: it loads the workbench code the code policy chooses from the bootstrap export, which I make sure exists first, and then runs the startup steps of the descriptor. {{gtClass:GtLStartImagePlanner}} adds me.
"
Class {
	#name : 'GtLWriteStartupScriptAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLWriteStartupScriptAction class >> jsonType [
	^ 'session.writeStartupScript'
]

{ #category : 'accessing' }
GtLWriteStartupScriptAction >> intent [
	^ 'writes the script the image runs at startup (ports, MCP services)'
]

{ #category : 'accessing' }
GtLWriteStartupScriptAction >> label [
	^ 'Write startup script'
]

{ #category : 'running' }
GtLWriteStartupScriptAction >> performIn: aContext [
	aContext
		message: (GtLStartupScript workSession: (self workSessionIn: aContext)) write fullName
]
