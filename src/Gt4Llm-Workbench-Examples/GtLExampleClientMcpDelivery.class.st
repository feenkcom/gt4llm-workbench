"
I am a client-shaped MCP delivery for examples: the run's own file of MCP servers, as {{gtClass:GtLRunMcpDelivery}} gives it, under a form choice of my own.

A client adds a way to deliver MCP servers to the agent the same way: a subclass with a form label marked `<gtLWorkbenchFormChoice: n>` ({{gtMethod:GtLExampleClientMcpDelivery class>>#formLabel}}) and a {{gtMethod:GtLExampleClientMcpDelivery>>#formChoice}}. I exist for the examples ({{gtMethod:GtLExampleClientMcpDelivery class>>#isOfferedOnlyInExamples}}), so only workbenches that name me offer me, and a request on another workbench refuses my choice, as its New session form does not show it. Used by {{gtMethod:GtLWorkbenchMcpDeliveryExamples>>#deliveryTheWorkbenchDoesNotOfferIsRefused}}.
"
Class {
	#name : 'GtLExampleClientMcpDelivery',
	#superclass : 'GtLRunMcpDelivery',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
