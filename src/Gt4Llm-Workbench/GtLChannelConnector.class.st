"
I open control channels to session images (the seam: fakes answer, hang, or are foreign images).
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
