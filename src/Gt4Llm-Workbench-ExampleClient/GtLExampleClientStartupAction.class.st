"
I am a startup step of an example client: a block step whose class lives outside the agent-image package, as a client's would.

A spec that lists me among its startup steps brings my package, Gt4Llm-Workbench-ExampleClient, into a fresh agent image, since a fresh agent image loads the package of every image-side step of its spec ({{gtMethod:GtLWorkSessionSpec>>#bootstrapPackages}}). So a client only subclasses {{gtClass:GtLBlockStartupAction}} (or another {{gtClass:GtLStartupAction}}) and adds its step to a spec or a profile; nothing in the workbench names it. My {{gtMethod:GtLExampleClientStartupAction class>>#jsonType}} is the type a spec writes for me. The examples of Gt4Llm-Workbench-Examples use me to check that a fresh agent image loads the package of a client's step and that the work session's session.json keeps that package.
"
Class {
	#name : 'GtLExampleClientStartupAction',
	#superclass : 'GtLBlockStartupAction',
	#category : 'Gt4Llm-Workbench-ExampleClient-Examples',
	#package : 'Gt4Llm-Workbench-ExampleClient',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleClientStartupAction class >> jsonType [
	^ 'example.client'
]
