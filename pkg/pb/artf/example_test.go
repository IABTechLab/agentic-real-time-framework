package artf_test

import (
	"context"
	"fmt"
	"net"

	"github.com/IABTechLab/agentic-real-time-framework/pkg/pb/artf"
	"google.golang.org/grpc"
	"google.golang.org/grpc/credentials/insecure"
	"google.golang.org/grpc/test/bufconn"
	"google.golang.org/protobuf/proto"
)

type echoAgent struct {
	artf.UnimplementedRTBExtensionPointServer
}

func (echoAgent) GetMutations(_ context.Context, req *artf.RTBRequest) (*artf.RTBResponse, error) {
	return &artf.RTBResponse{
		Id: req.Id,
		Mutations: []*artf.Mutation{{
			Intent: artf.Intent_ADD_EMBEDDINGS.Enum(),
			Op:     artf.Operation_OPERATION_ADD.Enum(),
		}},
	}, nil
}

// Register an agent and call it over an in-memory gRPC connection.
func ExampleRegisterRTBExtensionPointServer() {
	lis := bufconn.Listen(1 << 20)
	srv := grpc.NewServer()
	artf.RegisterRTBExtensionPointServer(srv, echoAgent{})
	go srv.Serve(lis)
	defer srv.Stop()

	conn, err := grpc.NewClient("passthrough:///bufnet",
		grpc.WithContextDialer(func(ctx context.Context, _ string) (net.Conn, error) {
			return lis.DialContext(ctx)
		}),
		grpc.WithTransportCredentials(insecure.NewCredentials()),
	)
	if err != nil {
		panic(err)
	}
	defer conn.Close()

	resp, err := artf.NewRTBExtensionPointClient(conn).GetMutations(context.Background(),
		&artf.RTBRequest{Id: proto.String("auction-1")})
	if err != nil {
		panic(err)
	}
	fmt.Println(resp.GetId(), resp.GetMutations()[0].GetIntent())
	// Output: auction-1 ADD_EMBEDDINGS
}
