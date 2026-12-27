"
I open the control channels from the workbench image to agent images.

I am a seam of the workbench's environment ({{gtMethod:GtLWorkbenchEnvironment>>#channelConnector}}): the image controller asks me for a connected channel of a kind ({{gtClass:GtLControlChannelKind}}) on a port, so that the examples can put a connector in my place whose channels answer, hang or reach the wrong image.
"
Class {
	#name : 'GtLChannelConnector',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'connecting' }
GtLChannelConnector >> connectTo: aPort kind: aChannelKind timeout: aDuration [
	^ aChannelKind newChannel
		port: aPort;
		timeout: aDuration;
		connect;
		yourself
]
