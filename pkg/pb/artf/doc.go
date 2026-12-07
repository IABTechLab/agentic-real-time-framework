// Package artf contains Go bindings for the Agentic RTB Framework (ARTF)
// protocol: the RTBRequest/RTBResponse messages, the Mutation and Intent
// types, and the RTBExtensionPoint gRPC service.
//
// The code is generated from proto/agenticrtbframework.proto and
// proto/agenticrtbframeworkservices.proto in this repository. Do not edit the
// *.pb.go files by hand; change the protos and run `make generate` from the
// repository root.
//
// Install with:
//
//	go get github.com/IABTechLab/agentic-real-time-framework/pkg
//
// A minimal agent implements RTBExtensionPointServer:
//
//	type agent struct {
//		artf.UnimplementedRTBExtensionPointServer
//	}
//
//	func (agent) GetMutations(ctx context.Context, req *artf.RTBRequest) (*artf.RTBResponse, error) {
//		return &artf.RTBResponse{Id: req.Id}, nil
//	}
//
//	s := grpc.NewServer()
//	artf.RegisterRTBExtensionPointServer(s, agent{})
//
// OpenRTB types referenced by these messages live in the sibling package
// github.com/IABTechLab/agentic-real-time-framework/pkg/pb/openrtb.
package artf
