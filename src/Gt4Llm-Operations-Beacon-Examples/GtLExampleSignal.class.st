"
I am a signal of a client for the Beacon examples: a call, or anything else that is not an operation event.

The examples emit me through an emitter ({{gtMethod:GtLBeaconEmitter>>#emit:}}) or around a block ({{gtMethod:GtLBeaconSignal class>>#key:event:data:around:emit:}}), as a client emits its tool calls or a change of its lease.
"
Class {
	#name : 'GtLExampleSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Operations-Beacon-Examples-Support',
	#package : 'Gt4Llm-Operations-Beacon-Examples',
	#tag : 'Support'
}
