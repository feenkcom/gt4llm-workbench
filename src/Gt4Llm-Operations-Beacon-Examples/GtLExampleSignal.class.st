"
I am a signal of a consumer for the Beacon examples: a call, or anything else that is not an operation event.

The examples emit me through an observer ({{gtMethod:GtLBeaconObserver>>#emit:}}) or around a block ({{gtMethod:GtLSignal class>>#key:event:data:around:emit:}}), as a consumer emits its tool calls or a change of its lease.
"
Class {
	#name : 'GtLExampleSignal',
	#superclass : 'GtLSignal',
	#category : 'Gt4Llm-Operations-Beacon-Examples-Support',
	#package : 'Gt4Llm-Operations-Beacon-Examples',
	#tag : 'Support'
}
