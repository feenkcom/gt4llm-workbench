"
I am a client-shaped MCP delivery for examples: the run's own file, as GtLRunMcpDelivery gives it, under a choice of my own. I exist for the examples (isOfferedOnlyInExamples), so only workbenches that name me offer me, and a request on another workbench refuses my choice, as the New session form does not show it.
"
Class {
	#name : 'GtLExampleClientMcpDelivery',
	#superclass : 'GtLRunMcpDelivery',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLExampleClientMcpDelivery class >> formLabel [
	<gtLWorkbenchFormChoice: 90>
	^ 'The run''s servers of an example client'
]

{ #category : 'testing' }
GtLExampleClientMcpDelivery class >> isOfferedOnlyInExamples [
	^ true
]

{ #category : 'persistence' }
GtLExampleClientMcpDelivery class >> jsonType [
	^ 'example.clientDelivery'
]

{ #category : 'accessing' }
GtLExampleClientMcpDelivery >> formChoice [
	^ #exampleClient
]
