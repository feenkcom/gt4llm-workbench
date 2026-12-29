"
I am the guard of an ACP launch: I fail it, before the ACP session is started, when the agent image cannot drive the agent kind through ACP.

The agent image needs {{gtPackage:Gt4Llm-ACP}} with the ACP client of the agent kind (an older GT has none, or none for Codex), and an ACP driver that starts more than Claude Code (an image that keeps older workbench code starts Claude Code for every request). {{gtMethod:GtLAcpRunMode>>#checkImageCanDriveAcpIn:}} asks the image through the control channel, and my failure says what is missing and what to do.

I come after the adapter is provisioned and before {{gtClass:GtLStartAcpSessionAction}}, so an image that cannot drive ACP never gets a start request.
"
Class {
	#name : 'GtLCheckImageDrivesAcpAction',
	#superclass : 'GtLAgentAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLCheckImageDrivesAcpAction class >> jsonType [
	^ 'agent.acp.checkImage'
]

{ #category : 'accessing' }
GtLCheckImageDrivesAcpAction >> intent [
	^ 'refuses when the agent image has no ACP client; nothing is started yet'
]

{ #category : 'accessing' }
GtLCheckImageDrivesAcpAction >> label [
	^ 'Check that the agent image can drive ACP'
]

{ #category : 'running' }
GtLCheckImageDrivesAcpAction >> performIn: aContext [
	aContext
		message: ((self runModeIn: aContext)
				checkImageCanDriveAcpIn: (self workSessionIn: aContext))
]
