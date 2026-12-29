#INCLUDE 'PROTHEUS.CH'
#INCLUDE 'APWEBSRV.CH'
#INCLUDE "TBICONN.CH"
//------------------------------------------------------------------
/*/PROGRAMA PARA INTEGRACAO VIA SOUP DO DEALERNET PARA O TOTVS 
    
@author     Claudio Guidi 
@since 		08/04/2025  
@version 	1.0
@type 		User function
/*/
//------------------------------------------------------------------- 
Static cCtrlErr	:= ""

/*/{Protheus.doc} WSDEALERNET
			WS Dealernet x Protheus

@type       WS
@author     
@since      29/08/2025
@return		lRet		,logical	,.t.=OK								 
@version 	12.1.2410
@project	CAOA
/*/
WSSERVICE WSDEALERNET Description "Integração Protheus x DealerNet"

	WSDATA sistema         				 	as String
	WSDATA data            				 	as String
	WSDATA hora            				 	as String
	WSDATA idLote          				 	as String

	WSDATA ContasAReceber  				 	as sContasAReceber
	WSDATA recebimentoCaixa					as sRecebimentoCaixa
	WSDATA fechamentoCaixa  				as sFechamentoCaixa
	WSDATA cliente          				as sCliente
	WSDATA fornecedores     				as sFornecedores
	WSDATA contabil 						as sContabil
	WSDATA ContasAPagar 					as sContasAPagar
	WSDATA oRet 							as sRet
	WSDATA oRetCliente						as sRetCliente
	WSDATA oRetFornece						as sRetFornece
	WSDATA oRetRecebCx						as sRetRecebCx
	WSDATA oRetFechaCx						as sRetFechaCx		
 
	WSMETHOD CriaDocumento  				Description "Incluir Contas a Receber"
	WSMETHOD CriaDocumentoP  				Description "Incluir Contas a Pagar"
	WSMETHOD LancamentoRecebimentoCaixa_Out	Description "Incluir Lançamento Recebimento Caixa"
	WSMETHOD FechamentoCaixa_Out  			Description "Incluir Lançamento Fechamento caixa"
	WSMETHOD CriaCliente 					Description "Incluir Clientes"
	WSMETHOD CriaFornecedor 				Description "Incluir Fornecedores"
	WSMETHOD Contabil_Out 					Description "Mov Contabil"

ENDWSSERVICE

WSSTRUCT sDocumentHeader
	WSDATA empresa	                 as String
	WSDATA divisao	                 as String
	WSDATA filial	                 as String
	WSDATA dataDocumento	         as String
	WSDATA tipoDocumento	         as String
	WSDATA dataLancamentoDocumento   as String
	WSDATA numeroDocumentoReferencia as String
	WSDATA chaveCabecalho1           as String
	WSDATA chaveCabecalho2           as String
	WSDATA textoCabecalhoDocumento   as String
	WSDATA motivoOperacao            as String
ENDWSSTRUCT

WSSTRUCT sAccountGL
	WSDATA numeroItemDocumentoContabilidade   as String optional
	WSDATA contaRazaoContabilidadeGeral       as String optional
	WSDATA divisao						      as String optional	//GUIDI CONTABIL
	WSDATA textoItem                          as String optional
	WSDATA tipoDocumento                      as String optional	//GUIDI CONTABIL
	WSDATA ContaRazaoDebito                   as String optional 	//GUIDI CONTABIL
	WSDATA ContaRazaoCredito                  as String optional 	//GUIDI CONTABIL
	WSDATA numeroAtribuicao                   as String optional
	WSDATA centroCusto                        as String optional
	WSDATA centroLucro                        as String optional
	WSDATA NumeroOrdem 					      as String optional	//GUIDI CONTABIL
	WSDATA Segmento 					      as String optional	//GUIDI CONTABIL
	WSDATA montanteMoedaPagamento             as Float  optional
	WSDATA montanteMoedaDocumento             as Float  optional	//GUIDI CONTABIL
	WSDATA montanteDescontoMoedaTipoMoeda     as Float  optional
ENDWSSTRUCT

WSSTRUCT sAccountReceivable
	WSDATA numeroItemDocumentoContabilidade as String	optional
	WSDATA numeroCliente 					as String	optional
	WSDATA chaveReferenciaParceiroNegocios1 as String	optional
	WSDATA chaveReferenciaParceiroNegocios2 as String	optional
	WSDATA chaveReferenciaItemDocumento     as String	optional
	WSDATA dataBaseParaCalculoVencimento    as String	optional
	WSDATA diasDeDesconto1                  as Float	optional
	WSDATA formaDePagamento                 as String	optional
	WSDATA numeroAtribuicao                 as String	optional
	WSDATA textoDoItem                      as String	optional
	WSDATA montanteMoedaPagamento           as Float	optional
	WSDATA chaveBreveUmBancoDaEmpresa       as String	optional
	WSDATA codigoDoRazaoEspecial            as String	optional
	WSDATA centroLucro                      as String	optional
	WSDATA montanteDescontoMoedaTipoMoeda   as Float	optional
	WSDATA codigoBancoCentral               as String	optional
	WSDATA idExterno                        as String	optional
ENDWSSTRUCT

WSSTRUCT sAccountPayable
	WSDATA idExterno                        as String	optional
	WSDATA numeroItemDocumentoContabilidade as String	optional
	WSDATA numeroContaFornecedor        	as String	optional
	WSDATA chaveReferenciaParceiroNegocios1 as String	optional
	WSDATA chaveReferenciaParceiroNegocios2 as String	optional
	WSDATA chaveReferenciaParceiroNegocios3 as String	optional
	WSDATA empresa	          		        as String	optional
	WSDATA divisao	                 	    as String	optional
	WSDATA dataBaseCalculoVencimento        as String	optional
	WSDATA diasDesconto1                    as Float	optional
	WSDATA chaveBloqueioPagamento           as String	optional
    WSDATA numeroAtribuicao                 as String	optional
	WSDATA textoITem                        as String	optional
	WSDATA filial	           		        as String	optional
	WSDATA montanteMoedaPagamento           as Float	optional
	WSDATA codigoRazaoEspecial              as String	optional
	WSDATA formaDePagamento					as String	optional
ENDWSSTRUCT

WSSTRUCT sRecebimentoCaixa	
	WSDATA documentos						as array of sItens_L
ENDWSSTRUCT

WSSTRUCT sItens_L
	WSDATA empresa                           as String
	WSDATA divisao                           as String
	WSDATA filial                            as String
	WSDATA cnpj                              as String
	WSDATA cpf                               as String
	WSDATA dataCaixa                         as String
	WSDATA numeroDocumentoContabilSAP        as String
	WSDATA anoDocumentoCriadoSAP             as String
	WSDATA numeroDocumentoReferencia         as String
	WSDATA numeroAtribuicao                  as String
	WSDATA numeroSequencialLinhasRecebimento as String
	WSDATA motivo                            as String
	WSDATA modalidade                        as String
	WSDATA numeroParcelaCorrespondente       as String
	WSDATA valorTotalDocumento               as Float
	WSDATA valorParcelaCorrespondente        as Float
	WSDATA textoItem                         as String
	WSDATA centroLucro                       as String
	WSDATA contaRazaoContabilidadeGeral      as String
	WSDATA codigoDocumentoParceiro           as String
	WSDATA numeroBanco                       as String
	WSDATA agencia                           as String
	WSDATA contaCorrente                     as String
	WSDATA numeroChequeRecebido              as String
	WSDATA pracaCheque                       as String
	WSDATA nomeClienteCheque                 as String      
	WSDATA cnpjOperadora                     as String
	WSDATA numeroLote                        as String
	WSDATA numeroNSU                         as String
	WSDATA dataNSU                           as String
	WSDATA codMovimento                      as String
	WSDATA valorTaxaADM                      as Float
	WSDATA percentualTaxaADM                 as Float
	WSDATA dataVencimentoParcela             as String
	WSDATA maquineta                         as String
	WSDATA PDV                               as String
ENDWSSTRUCT

WSSTRUCT sFechamentoCaixa
	WSDATA codigoDocumentoParceiro           as String
	WSDATA empresa	                         as String
	WSDATA divisao	                         as String
	WSDATA filial	                         as String
	WSDATA dataCaixa	                     as String
	WSDATA textoCabecalho                    as String
	WSDATA dataLancamentoSAP                 as String
	WSDATA tipoDocumento                     as String
	WSDATA contaContabilLoja                 as String
	WSDATA historicoContabilFechamento       as String
	WSDATA valorLancamentoCreditoNegativo    as Float
	WSDATA contaTransitoriaDebito            as String
//	WSDATA centroLucro						 as String optional
	WSDATA valorLancamentoDebito             as Float
	WSDATA modalidade                        as String
ENDWSSTRUCT

WSSTRUCT sFechamentoCaixaWebservice
	WSDATA sistema    						as String
	WSDATA data       						as String
	WSDATA hora       						as String
	WSDATA idLote     						as String
ENDWSSTRUCT

WSSTRUCT sRet
	WSDATA status 							as String
	WSDATA mensagem 						as String
ENDWSSTRUCT 

WSSTRUCT sContasAReceber
	WSDATA sistema          				as String
	WSDATA data             				as String
	WSDATA hora             				as String
	WSDATA idLote           				as String
	WSDATA documentos       				as array of sdocumentos
ENDWSSTRUCT 

WSSTRUCT sContasAPagar
	WSDATA sistema							as String
	WSDATA data								as String
	WSDATA hora								as String
	WSDATA idLote							as String
	WSDATA documentos						as array of sdocumentos_P
ENDWSSTRUCT

WSSTRUCT sContabil 
	WSDATA sistema							as String
	WSDATA data								as String
	WSDATA hora								as String
	WSDATA idLote							as String
	WSDATA documentos						as array of sdocumentos_2
ENDWSSTRUCT

WSSTRUCT sdocumentos
	WSDATA DocumentHeader    				as sDocumentHeader
	WSDATA AccountGL         				as array of sAccountGL optional
	WSDATA AccountReceivable 				as array of sAccountReceivable optional
ENDWSSTRUCT

WSSTRUCT sdocumentos_P
	WSDATA DocumentHeader					as sDocumentHeader
	WSDATA AccountGL 						as array of sAccountGL optional
	WSDATA AccountPayable 					as array of sAccountPayable optional
ENDWSSTRUCT

WSSTRUCT sdocumentos_2
	WSDATA DocumentHeader    				as sDocumentHeader
	WSDATA AccountGL         				as array of sAccountGL optional
ENDWSSTRUCT

WSSTRUCT scliente   
	WSDATA grupoDeClientes	                 as String
	WSDATA codigoClienteParceiro	         as String
	WSDATA numeroAntigoConta	  	         as String
	WSDATA grupoContasCliente                as String 
	WSDATA cnpj	                             as String
	WSDATA cpf	                             as String
	WSDATA inscricaoEstadual                 as String
	WSDATA inscricaoMunicipal	             as String
	WSDATA registroEstrangeiro               as String
	WSDATA nome1                             as String
	WSDATA nome2                             as String
	WSDATA telefone1                         as String
	WSDATA telefone2                         as String
	WSDATA telefoneCelular                   as String
	WSDATA email                             as String
	WSDATA rua                               as String
	WSDATA numeroRua                         as String
	WSDATA complemento                       as String
	WSDATA bairro                            as String
	WSDATA codigoPostal                      as String
	WSDATA cidade                            as String
	WSDATA regiao                            as String
	WSDATA pais                              as String
	WSDATA classificacaoClientes             as String
	WSDATA idioma                            as String
	WSDATA pessoaContatoSobrenome            as String
	WSDATA pessoaContatoNome                 as String      
	WSDATA deptoContato                      as String
	WSDATA cargoContato                      as String
	WSDATA telefoneContato                   as String
	WSDATA emailContato                      as String
	WSDATA sexoContato                       as String
	WSDATA suframa                           as String
	WSDATA moeda                             as String
	WSDATA contribuinteICMS                  as String
	WSDATA contaCliente                      as String
	WSDATA classificacaoFiscalCliente        as String
ENDWSSTRUCT

WSSTRUCT sClientes
	WSDATA sistema    						as String
	WSDATA data       						as String
	WSDATA hora       						as String
	WSDATA idLote     						as String
ENDWSSTRUCT

WSSTRUCT sfornecedores
	WSDATA codigoFornecedorParceiro          as String
	WSDATA CPFCNPJ                           as String
	WSDATA nome1                             as String
	WSDATA nome2                             as String
	WSDATA endereco                          as String
	WSDATA numero                            as String
	WSDATA bairro                            as String
	WSDATA CEP                               as String
	WSDATA cidade                            as String
	WSDATA regiao                            as String
	WSDATA telefonefixo                      as String
	WSDATA telefoneCelular                   as String
	WSDATA email                             as String
	WSDATA marcacaoFornecedorPessoaFisica    as String
	WSDATA logProcessamento                  as String
	WSDATA inscricaoEstadual                 as String
	WSDATA inscricaoMunicipal                as String
ENDWSSTRUCT

WSSTRUCT sFornecedor  
	WSDATA sistema							as String
	WSDATA data								as String
	WSDATA hora								as String
	WSDATA idLote							as String
ENDWSSTRUCT

WSSTRUCT sRetCliente
	WSDATA empresa 							as String
	WSDATA filial 							as String
	WSDATA divisao							as String
	WSDATA documentoIdentificador			as String	
	WSDATA codigoParceiro					as String	
	WSDATA codigoERP						as String
	WSDATA status							as String
	WSDATA mensagem							as String	
ENDWSSTRUCT 

WSSTRUCT sRetFornece
	WSDATA empresa 							as String
	WSDATA filial 							as String
	WSDATA divisao							as String
	WSDATA documentoIdentificador			as String	
	WSDATA codigoParceiro					as String	
	WSDATA codigoERP						as String
	WSDATA status							as String
	WSDATA mensagem							as String	
ENDWSSTRUCT 

WSSTRUCT sRetRecebCx	
	WSDATA status							as String
	WSDATA mensagem							as String	
ENDWSSTRUCT  

WSSTRUCT sRetFechaCx	
	WSDATA status							as String
	WSDATA mensagem							as String	
ENDWSSTRUCT  
//---
/*/{Protheus.doc} CriaCliente
			EndPoint - CriaCliente

@type       EndPoint
@author     Alexandre Caetano
@since      29/08/2025

@return		lRet		,logical	,.t.=OK
									 
@version 	12.1.2410
@project	CAOA
/*/
WSMETHOD CriaCliente WSRECEIVE sistema, data, hora, idLote, Cliente WSSEND oRetCliente WSSERVICE WSDEALERNET
	Local aDadosZZV			as array
	Local cMsRet			as character	
	Local cXmlCNPJ			as character	
	Local cXmlCPF			as character		
	Local cStRet			as character
	Local cCodSA1			as character
	Local cCgc				as character
	Local cMsOK				as character	
	Local cFilZZV			as character
	Local cXMLCEP			as character
	Local cXmleMail			as character
	Local cStPrc			as character	
	Local cCodMun			as character
	Local bErro	 			as codeblock
	Local lVldOK			as logical	
	Local lVldZZV			as logical
	Local lVldEmail			as logical		

	DbSelectArea("ZZV")

	cCtrlErr				:= ""
	bErro	        		:= ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução

	//Se não tiver Filial logada abre Filial
	if Empty(cFilAnt)
		cFilAnt	:= "2010022001"
		cNumEmp	:= cEmpAnt + cFilAnt		
	Endif
	//---
	
	Begin Sequence

		aDadosZZV			:= {}
		cMsRet				:= StampFSW()
		lVldOK				:= .T.
		lVldZZV				:= .T.
		cStRet				:= "1"
		cCodSA1				:= ""
		cCgc				:= ""
		cMsOK				:= StampFSW() + "Cliente Recebido com sucesso"
		cStPrc				:= "9"
		cCodMun				:= ""
	
		//Dados para validação de duplicidade
		cXmlCNPJ			:= PadR( ::cliente:cnpj	 ,GetSX3Cache("ZZV_CNPJ"	,"X3_TAMANHO") )
		cXmlCPF				:= PadR( ::cliente:cpf	 ,GetSX3Cache("ZZV_CPF"		,"X3_TAMANHO") )

		aAdd( aDadosZZV	,cXmlCNPJ	)
		aAdd( aDadosZZV	,cXmlCPF	)
		//---

		//Valida campos obrigatórios
		if Empty( ::cliente:bairro )
			lVldOK			:= .F.
			cMsRet			+= "Bairro não enviado - Campo obrigatório " 				+ CRLF
		Endif

		if Empty( ::cliente:codigoPostal )
			lVldOK			:= .F.
			cMsRet			+= "CEP não enviado - Campo obrigatório "  					+ CRLF
		Else	
			
			cXMLCEP	:= Alltrim( StrTran( ::cliente:codigoPostal				,'-'	,''	) )
			cXMLCID	:= Upper( FWNoAccent( Alltrim( ::cliente:cidade		) ) )
			cXMLUF	:= Upper( FWNoAccent( Alltrim( ::cliente:regiao 	) ) )
			
			if !U_F01DealC( cXMLCEP	,cXMLCID	,cXMLUF	,@cMsRet	,@cCodMun )
				lVldOK		:= .F.
			Endif

		Endif

		if Empty( ::cliente:pais  )
			lVldOK			:= .F.
			cMsRet			+= "Pais não enviado - Campo obrigatório "  				+ CRLF
		Endif

		cXmleMail2			:= Alltrim( ::cliente:emailContato )
		cXmleMail			:= Alltrim( ::cliente:email  )

		if Empty( cXmleMail )
			lVldOK			:= .F.
			cMsRet			+=  "e-Mail não enviado - Campo obrigatório "  				+ CRLF
		Else		
			lVldEmail		:= U_F01DealA( cXmleMail	,@cMsRet)
		Endif

		if Empty( ::cliente:contribuinteICMS )
			lVldOK			:= .F.
			cMsRet			+=  "Contribuinte ICMS não enviado - Campo obrigatório "  	+ CRLF
		Endif
		//---

		If !(Alltrim( ::cliente:grupoContasCliente ) $ "ZCPF|ZCPJ|ZCEX|ZCRI|ZCRC") // Chamado 000910

			lVldOK		:= .F.
			cMsRet		+=  " GRUPOCONTASCLIENTE Inválido: " +Alltrim( ::cliente:grupoContasCliente ) + CRLF

        ElseIf Alltrim( ::cliente:grupoContasCliente ) == "ZCEX"

			if Empty( ::cliente:registroEstrangeiro )

				lVldOK		:= .F.
				cMsRet		+=  "Número do Regristro Enstrangeiro não enviado "  		+ CRLF

			Endif

		Else
			//Valida se CGC ja existe - e se campos obrigatórios estão preenchidos
			lVldZZV	:= VldZZV(aDadosZZV	,@cMsRet	,@cCGC)					
			
		Endif

		cFilZZV	:= FWxFilial("ZZV")

		//Dados OK - Grava Cliente
		RecLock("ZZV",.T.) 		
			ZZV->ZZV_FILIAL 		:= cFilZZV
			ZZV->ZZV_GRPCLI         := ::cliente:grupoDeClientes
			ZZV->ZZV_CLIPAR         := ::cliente:codigoClienteParceiro	                         
			ZZV->ZZV_NUMCON         := ::cliente:numeroAntigoConta	             
			ZZV->ZZV_GRCTCL         := ::cliente:grupoContasCliente                        
			ZZV->ZZV_CNPJ           := ::cliente:cnpj	                             
			ZZV->ZZV_CPF            := ::cliente:cpf	                             
			ZZV->ZZV_INSCRE         := ::cliente:inscricaoEstadual                 
			ZZV->ZZV_INSCRM         := ::cliente:inscricaoMunicipal	             
			ZZV->ZZV_ESTRAN         := ::cliente:registroEstrangeiro               
			ZZV->ZZV_NOM1           := ::cliente:nome1                             
			ZZV->ZZV_NOM2           := ::cliente:nome2                             
			ZZV->ZZV_TEL1           := ::cliente:telefone1                         
			ZZV->ZZV_TEL2           := ::cliente:telefone2                         
			ZZV->ZZV_TELCEL         := ::cliente:telefoneCelular                   
			ZZV->ZZV_EMAIL          := cXmleMail
			ZZV->ZZV_END            := ::cliente:rua                               
			ZZV->ZZV_NUMERO         := ::cliente:numeroRua                         
			ZZV->ZZV_COMPL          := ::cliente:complemento                       
			ZZV->ZZV_BAIRRO         := ::cliente:bairro                            
			ZZV->ZZV_CODPOS         := cXMLCEP                  
			ZZV->ZZV_CIDADE         := cXMLCID	                           
			ZZV->ZZV_REGIAO         := cXMLUF	                           
			ZZV->ZZV_PAIS           := ::cliente:pais  
			ZZV->ZZV_CLASCL         := ::cliente:classificacaoClientes                            
			ZZV->ZZV_IDIOMA         := ::cliente:idioma   
			ZZV->ZZV_SOBRNO         := ::cliente:pessoaContatoSobrenome            
			ZZV->ZZV_NOME           := ::cliente:pessoaContatoNome                       
			ZZV->ZZV_DEPCON         := ::cliente:deptoContato                      
			ZZV->ZZV_CARGO          := ::cliente:cargoContato                      
			ZZV->ZZV_FONECO         := ::cliente:telefoneContato                   
			ZZV->ZZV_EMAILC         := cXmleMail2         
			ZZV->ZZV_SEXOCO         := ::cliente:sexoContato                       
			ZZV->ZZV_SUFRAM         := ::cliente:suframa                           
			ZZV->ZZV_MOEDA          := ::cliente:moeda                             
			ZZV->ZZV_ICMCON         := ::cliente:contribuinteICMS   
			ZZV->ZZV_CONTCL         := ::cliente:contaCliente               
			ZZV->ZZV_CLASFI         := ::cliente:classificacaoFiscalCliente
			ZZV->ZZV_CODMUN			:= cCodMun		

			cStRet					:= iif( lVldZZV .and. lVldOK .and. lVldEmail	,"1"	,"9")

			//ACSJ - Campos Controle de Recebimento
			ZZV->ZZV_ID	  			:= FWUUIDV4()
			ZZV->ZZV_STAREC        	:= cStRet
			ZZV->ZZV_STATUS			:= iif( lVldZZV .and. lVldOK .and. lVldEmail	,"0"	,"9")
			ZZV->ZZV_DATREC			:= date()
			ZZV->ZZV_HORREC			:= time()
			ZZV->ZZV_MSGREC			:= iif( lVldZZV .and. lVldOK .and. lVldEmail	,cMsOK	,cMsRet)
			//---						
		ZZV->( MsUnlock() )							

	End Sequence

	ErrorBlock( bErro )

	If !Empty(cCtrlErr) //Erro de Execução [Log em console]

        Help(	NIL											,;  
                NIL											,;
                "WS_Dealernet-CriaCliente"                 ,;
                NIL											,; 
                cCtrlErr						            ,;
                1											,;	 
                0											,;
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                {"Contate o administrador Protheus"}	     ;
            )    

		FwLogMsg(	"FATAL"									,;		//cSeverity
					NIL										,;		//cTransactionId
					"WS_Dealernet-CriaCliente"	    		,; 		//cGroup
					"WS_Dealernet-CriaCliente"    			,;		//cCategory
					""										,;		//cStep
					""										,;		//cMsgId
					cCtrlErr								,;		//cMessage
					0										,;		//nMensure
					0										,; 		//nElapseTime
					{}		 								 ;		//aMessage
				)    

		cStRet	:= "9"
		cMsRet	:= "Erro - " + cCtrlErr
		lVldOK	:= .F.
		
	Endif	

	if lVldZZV .and. lVldOK	.and. lVldEmail

		//Processamento
		cCodSA1 := U_FSJbPrc1(@cMsRet)
		//---		

		if Empty( cCodSA1  )			
			cStPrc	:= "9"
			lVldOK	:= .f.
		Else
			cStPrc	:= "1"			
		Endif
		
		RecLock( "ZZV"	,.F.)
			ZZV->ZZV_STATUS	:= cStPrc
			ZZV->ZZV_DATPRC	:= date()
			ZZV->ZZV_HORPRC	:= time()
			ZZV->ZZV_MSGPRC	:= ZZV->ZZV_MSGPRC	+ CRLF +  cMsRet
		ZZV->( msUnLock() )

	Endif

	::oRetCliente:empresa					:= cEmpAnt
	::oRetCliente:filial					:= cFilAnt
	::oRetCliente:divisao					:= ""
	::oRetCliente:documentoIdentificador	:= cCgc
	::oRetCliente:codigoParceiro			:= ::cliente:codigoClienteParceiro
	::oRetCliente:codigoERP					:= cCodSA1
	::oRetCliente:status	 				:= cStPrc
	::oRetCliente:mensagem	 				:= cMsRet

Return( .T. )
/*/{Protheus.doc} CriaFornecedor
			EndPoint - CriaCliente

@type       EndPoint
@author     Alexandre Caetano
@since      27/08/2025
@version 	12.1.2410
@project	CAOA
/*/
WSMETHOD CriaFornecedor WSRECEIVE sistema, data, hora, idLote, Fornecedores WSSEND oRetFornece WSSERVICE WSDEALERNET
	Local aDadosZZX		as array
	Local cMsRet		as character	
	Local cXmlCNPJ		as character			
	Local cStRet		as character
	Local cCodSA2		as character
	Local cCgc			as character
	Local cFilZZX		as character
	Local cMsOK			as character
	Local bErro	 		as codeblock
	Local lVldOK		as logical	
	Local lVldZZX		as logical
		
	DbSelectArea("ZZX")

	cCtrlErr			:= ""
	bErro	        	:= ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução

	//Se não tiver Filial logada abre Filial
	if Empty(cFilAnt)
		cFilAnt	:= "2010022001"
		cNumEmp	:= cEmpAnt + cFilAnt		
	Endif
	//---
	
	Begin Sequence

		aDadosZZX		:= {}
		cMsRet			:= StampFSW()
		lVldOK			:= .T.
		lVldZZX			:= .T.
		cStRet			:= "1"
		cCgc			:= ""
		cCodSA2			:= ""
		cMsOK			:= StampFSW() + "Fornecedor Recebido com sucesso"			

		//Dados para validação de duplicidade
		cXmlCNPJ		:= PadR( ::fornecedores:CPFCNPJ	 ,GetSX3Cache("A2_CGC"	,"X3_TAMANHO") )

		aAdd( aDadosZZX	,cXmlCNPJ	)
		//---

		//Valida campos obrigatórios
		if Empty( ::fornecedores:bairro  )
			lVldOK			:= .F.
			cMsRet			+= "Bairro não enviado - Campo obrigatório"	+ CRLF
		Endif

		if Empty( ::fornecedores:CEP  )
			lVldOK			:= .F.
			cMsRet			+= "CEP não enviado - Campo obrigatório"	+ CRLF
		Endif
		
		if Empty( ::fornecedores:email  )

			lVldOK			:= .F.
			cMsRet			+= "e-Mail não enviado - Campo obrigatório"	+ CRLF

		Else

			lVldEmail		:= U_F01DealA( ::fornecedores:email	,@cMsRet)
		
		Endif	

		cCgc	:= cXmlCNPJ

		//Valida se CGC ja existe - e se campos obrigatórios estão preenchidos
		lVldZZX	:= VldZZX(aDadosZZX	,@cMsRet	,@cCgc	) 

		cFilZZX	:= FWxFilial("ZZX")
		
		//Dados OK - Grava Fornecedor
		RecLock("ZZX",.T.) 	
			ZZX->ZZX_FILIAL			:= cFilZZX
			ZZX->ZZX_CODFOR         := ::fornecedores:codigoFornecedorParceiro
			ZZX->ZZX_CNPJ           := cCgc	                             
			ZZX->ZZX_NOM1           := ::fornecedores:nome1                             
			ZZX->ZZX_NOM2           := ::fornecedores:nome2            
			ZZX->ZZX_END            := ::fornecedores:endereco                              
			ZZX->ZZX_NUMERO         := ::fornecedores:numero                         
			ZZX->ZZX_BAIRRO         := ::fornecedores:bairro                            
			ZZX->ZZX_CEP            := ::fornecedores:CEP                      
			ZZX->ZZX_CIDADE         := ::fornecedores:cidade                            
			ZZX->ZZX_EST            := ::fornecedores:regiao                            
			ZZX->ZZX_TEL1           := ::fornecedores:telefonefixo                          
			ZZX->ZZX_TELCEL         := ::fornecedores:telefoneCelular                   
			ZZX->ZZX_EMAIL          := ::fornecedores:email
			ZZX->ZZX_TIPO           := ::fornecedores:marcacaoFornecedorPessoaFisica   
			ZZX->ZZX_LOG            := ::fornecedores:logProcessamento                            
			ZZX->ZZX_INSCRE         := ::fornecedores:inscricaoEstadual                 
			ZZX->ZZX_INSCRM         := ::fornecedores:inscricaoMunicipal	
			ZZX->ZZX_ID		        := FWUUIDV4()	  
			ZZX->ZZX_STAREC        	:= iif( lVldZZX .and. lVldOK	,"1"	,"9")		//1=OK/9=Erro
			ZZX->ZZX_MSGREC        	:= iif( lVldZZX .and. lVldOK	,cMsOK	,cMsRet)
			ZZX->ZZX_DATREC			:= date()
			ZZX->ZZX_HORREC			:= time()
		ZZX->( MsUnlock() )

	End Sequence

	ErrorBlock( bErro )

	If !Empty(cCtrlErr) //Erro de Execução

        Help(	NIL											,;  
                NIL											,;
                "WS_Dealernet-CriaFornecedor"               ,;
                NIL											,; 
                cCtrlErr						            ,;
                1											,;	 
                0											,;
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                {"Contate o administrador Protheus"}	     ;
            )    

		//Log em console
		FwLogMsg(	"FATAL"									,;		//cSeverity
					NIL										,;		//cTransactionId
					"WS_Dealernet-CriaCliente"	    		,; 		//cGroup
					"WS_Dealernet-CriaCliente"    			,;		//cCategory
					""										,;		//cStep
					""										,;		//cMsgId
					cCtrlErr								,;		//cMessage
					0										,;		//nMensure
					0										,; 		//nElapseTime
					{}		 								 ;		//aMessage
				)    

		cStRet	:= "9"
		cMsRet	:= "Erro - " + cCtrlErr
		lVldOK	:= .F.

	Endif	
	
	if lVldZZX .and. lVldOK
		
		//Processamento
		cCodSA2 := u_FSJbPrc2(@cMsRet)
		//---

		if Empty( cCodSA2  )				
			cStRet	:= "9"
		Endif

	Endif

	::oRetFornece:empresa					:= cEmpAnt
	::oRetFornece:filial					:= cFilAnt
	::oRetFornece:divisao					:= ""
	::oRetFornece:documentoIdentificador	:= cCgc
	::oRetFornece:codigoParceiro			:= ::fornecedores:codigoFornecedorParceiro
	::oRetFornece:codigoERP					:= cCodSA2
	::oRetFornece:status	 				:= cStRet
	::oRetFornece:mensagem	 				:= cMsRet

Return(.T.)
/*/{Protheus.doc} CriaDocumento
			EndPoint - CriaDocumento

			Contas a Receber

@type       EndPoint
@author     Alexandre Caetano
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
WSMETHOD CriaDocumento WSRECEIVE ContasAReceber WSSEND oRet WSSERVICE WSDEALERNET
	Local aDadosCtb		as array
	Local aHstCons		as array
	Local cAliasTMP		as character
	Local cCtrlErr		as character
	Local cMsgVld		as character
	Local cP45Chass		as character
	Local cP45Placa		as character
	Local cXmlFil		as character
	Local cXmlEmp		as character
	Local cXmlDiv		as character
	Local cXmlNum		as character
	Local cXmlMot		as character
	Local cXmlTip		as character
	Local cXmlLot       as characater
	Local cXmlDat		as character
	Local cXmlHor		as character
	Local cXmlRzCtb		as character
	Local cXmlCcCtb		as character
	Local cXmlClCtb		as character
	Local cXmlCGCCl		as character
	Local cXmlCndpg		as character
	Local cFS_DPC		as character
	Local cFS_ACS		as character
	Local cA1Nome		as character
	Local cXmlNumAux	as character
	Local cXmlNumAtr	as character
	Local cMsOK			as character	
	Local cStaRet		as character
	Local cXmlCodEsp	as character
	Local cXmlDtBs		as character
	Local cMsgRec		as character
	//Local cAliasSE1		as character
	Local cMsgUlt		as character
	Local cE1Num		as character
	Local cE1Pre		as character
	Local cAliasZZU		as character
	Local cTpSE1		as character
	Local cHistCons		as character
	Local bErro			as codeblock
	Local lRegVld		as logical
	Local lError		as logical
	Local lDup          as logical
	Local nDiasDes		as numeric
	Local n_Ite 		as numeric
	Local nTotGL		as numeric
	Local nPos1			as numeric
	Local n_Lin			as numeric

	cCtrlErr			:= ""
	bErro	        	:= ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução
	
	Begin Sequence

		n_Ite 			:= 0
		nTotGL			:= 0
		aDadosCtb		:= {}
		aHstCons		:= {}
		lRegVld			:= .T.
		cMsgVld			:= ""
		cA1Nome			:= ""
		cMsOK			:= "Dados Contas a Receber Recebidos com Sucesso"	
		cXmlCodEsp		:= ""
		cP45Placa		:= ""
		cP45Chass		:= ""
		cHistCons		:= ""

		lError			:= .f.

		//Valida TAG |DOCUMENTOS| 
		if Len(::ContasAReceber:documentos) <> 1
			cMsgVld	:= StampFSW() + "Falha no recebimento - IDLOTE: " + AllTrim(::ContasAReceber:idLote) + "|DOCUMENTOS: Inválido."
			cStaRet := "9"
			BREAK
		Endif			

		//DOCUMENTHEADER
		//Código especial deve ser o mesmo para todos os itens
		cXmlCodEsp	:= Alltrim( ::ContasAReceber:documentos[1]:AccountReceivable[1]:codigoDoRazaoEspecial )
		cXmlEmp	    := AllTrim(::ContasAReceber:documentos[1]:DocumentHeader:empresa)
		cXmlFil	    := AllTrim(::ContasAReceber:documentos[1]:DocumentHeader:filial)
		cXmlDiv	    := AllTrim(::ContasAReceber:documentos[1]:DocumentHeader:divisao)
		cXmlNum	    := Alltrim(::ContasAReceber:documentos[1]:DocumentHeader:numeroDocumentoReferencia)
		cXmlMot	    := Alltrim(::ContasAReceber:documentos[1]:DocumentHeader:motivooperacao)	
		cXmlTip	    := AllTrim(::ContasAReceber:documentos[1]:DocumentHeader:tipoDocumento)
		cXmlDat	    := StrTran(::ContasAReceber:Data ,'-' ,'')
		cXmlHor	    := AllTrim(::ContasAReceber:Hora)
		cXmlLot	    := AllTrim(::ContasAReceber:idLote)

		//Validacao Empresa, Filial e Divisao
		If !ValidSM0(cXmlEmp, cXmlFil, cXmlDiv, @cMsgVld)
			cStaRet := "9"
			BREAK
		EndIf

		//Armazenando dados da chave
		cXmlEmp		:= PadR( cXmlEmp	,GetSX3Cache("ZZT_EMP"		,"X3_TAMANHO") 	)
		cXmlFil		:= PadR( cXmlFil	,GetSX3Cache("ZZT_FIL"		,"X3_TAMANHO") 	)
		cXmlDiv		:= PadR( cXmlDiv	,GetSX3Cache("ZZT_DIVIS"	,"X3_TAMANHO") 	)
		cXmlNum		:= PadR( cXmlNum	,GetSX3Cache("ZZT_NUMDOC"	,"X3_TAMANHO") 	)
		cXmlTip		:= PadR( cXmlTip	,GetSX3Cache("ED_XTIPO"		,"X3_TAMANHO") 	)
		cXmlLot   	:= PadR( cXmlLot	,GetSX3Cache("ZZT_IDLOTE"	,"X3_TAMANHO")  )
		
		//Verifica se já foi enviado ao Protheus duplicidade de lote - exceto MEMO
		/*
		IF cXmlCodEsp <> "F"
			ZZT->(DbSetOrder(2)) 
			ZZT->(DbSeek(xFilial("ZZT")+cXmlLot+cXmlEmp+cXmlFil+cXmlDiv))
			While ZZT->(!Eof()) .And. ZZT->(ZZT_FILIAL+ZZT_IDLOTE+ZZT_EMP+ZZT_FIL+ZZT_DIVIS) == xFilial("ZZT")+cXmlLot+cXmlEmp+cXmlFil+cXmlDiv
				If ZZT->ZZT_FIL	== cXmlFil .And. ZZT->ZZT_STAREC == "1"	.And. AllTrim(ZZT->ZZT_MOTOPE) == cXmlMot
					cMsgVld	+= 	"IDLOTE: "+AllTrim(cXmlLot)+" Duplicidade de lotes na integração.|"
					Exit
				EndIf
				ZZT->(DbSkip())
			End
		Endif
		*/		
		//Validacao da Natureza Tipo CAOA - ED_USO (0=Livre; 1=Contas a receber; 2=Contas a pagar; 3=Mov. Bancario)
		If Empty(cXmlTip)
			cMsgVld	+= "TIPODOCUMENTO: Não informado.|"
		Else
			cAliasTMP	:= "SELECT ISNULL(ED_CODIGO,'') AS CODSED FROM " +RetSqlName("SED") + " "
			cAliasTMP	+= "WHERE D_E_L_E_T_ = ? AND ED_FILIAL = ? AND ED_XTIPO = ? AND ED_MSBLQL <> ? AND ED_USO IN (?,?)"
			If Empty(MPSysExecScalar(ChangeQuery(cAliasTMP),"CODSED",{' ',xFilial("SED"),cXmlTip,'1','0','1'}))
				cMsgVld	+= "TIPODOCUMENTO: " + AllTrim(cXmlTip) + " Inválido.|"
			EndIf
		EndIf

		If Len(::ContasAReceber:documentos[1]:AccountGL) > 0
			//Validacao do Periodo Contabil - CTG_STATUS (1=Aberto;2=Fechado;3=Transportado;4=Bloqueado)
			cAliasTMP	:= "SELECT CTG_STATUS AS STATUS FROM " + RetsqlName("CTG") + " "
			cAliasTMP	+= "WHERE D_E_L_E_T_ = ? AND CTG_FILIAL = ? AND CTG_DTINI <= ? AND CTG_DTFIM >= ?"
			If MpSysExecScalar(ChangeQuery(cAliasTMP),"STATUS",{' ',xFilial("CTG"),cXmlDat,cXmlDat}) <> "1"
				cMsgVld	+= "DATADOCUMENTO: " + DTOC(STOD(cXmlDat)) + " Período Contábil inválido.|"
			EndIf
		EndIf
	
		if !( "|"+cXmlMot+"|" $ "|1|2|4|" )
			cMsgVld	+= "MOTIVOOPERACAO: " + cXmlMot	+" Inválido.|"
		Endif									

		if Len(::ContasAReceber:documentos[1]:AccountReceivable) < 1 
			cMsgVld	+= "ACCOUNTRECEIVABLE: Não enviada.|"
		Else

			if cXmlCodEsp <> "F"

				if Len(::ContasAReceber:documentos[1]:AccountGL) < 1
					cMsgVld	+= "ACCOUNTGL: Não enviada.|"
				Endif

				//Busca dados da MEMO
				//Amarração pelo Numero Atribuição
				cXmlNumAux	:= ::ContasAReceber:documentos[1]:AccountReceivable[1]:numeroAtribuicao					

				cAliasTMP	:= GetNextAlias()

				BeginSQL Alias cAliasTMP

					SELECT 	DISTINCT P45_PLACA	,P45_CHASSI
					FROM 	%table:P45% P45
					WHERE 	P45_FILIAL =	%xFilial:P45%
						AND P45_NUMATR =	%exp:cXmlNumAux%
						AND P45_CODESP =	'F'					
						AND P45.%notdel%

				EndSQL

				if (cAliasTMP)->( !EoF() )

					cP45Placa	:= (cAliasTMP)->P45_PLACA
					cP45Chass	:= (cAliasTMP)->P45_CHASSI
					
				Endif
				
				(cAliasTMP)->( dbCloseArea() )
				//-----------

			Endif

			cFS_DPC		:= SuperGetMV( "FS_DLRNETA"	,.f.	,"2120101005")
			cFS_ACS		:= SuperGetMV( "FS_DLRNETB"	,.f.	,"2120101004")

			dbSelectArea("ZZT")
			ZZT->( dbSetOrder(1) ) 	//ZZT_FILIAL+ZZT_EMP+ZZT_DIVIS+ZZT_DATA+ZZT_NUMDOC

			dbSelectArea("P45")
			P45->( dbSetOrder(1) ) 	//P45_FILIAL+P45_EMP+P45_DIVIS+P45_DATA+P45_NUMDOC	
			
			//Dados validação do Cliente - MEMO
			if cXmlMot == "1" .AND. AllTrim(cXmlCodEsp) == "F"
				cXmlCGCCl	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[1]:NUMEROCLIENTE				,GetSX3Cache("A1_CGC"		,"X3_TAMANHO") )	
				If !VldSA1( cXmlCGCCl	,@cMsgVld	,@cA1Nome 	)		//Validação Cliente								  						
					cMsgVld += "NUMEROCLIENTE: " + AllTrim(cXmlCGCCl) + " Não localizado.|"
				EndIf			
			Endif

			if cXmlMot == "1" .AND. cXmlCodEsp <> "F"		

				nPos1	:= At( "/"	,Alltrim(cXmlNum) )	
				cE1Num	:= PadR( Substr( Alltrim(cXmlNum)	,1				,( nPos1 - 1 )	)	,GetSX3Cache( "E1_NUM"		,"X3_TAMANHO") )
				cE1Pre	:= PadR( Substr( Alltrim(cXmlNum)	,(nPos1 + 1)					)	,GetSX3Cache( "E1_PREFIXO"	,"X3_TAMANHO") )
								
				cAliasSE1	:= GetNextAlias()

				BeginSQL Alias cAliasSE1

					SELECT 	ZZT.R_E_C_N_O_ AS RECZZT
					FROM 	%table:SE1% SE1

					JOIN	%table:P45% P45 ON	(		P45_FILIAL	= %xFilial:P45%
													AND P45_EMP 	= %exp:cXmlEmp%
													AND P45_DIVIS 	= %exp:cXmlDiv%												
													AND P45_FIL		= %exp:cXmlFil%														
													AND P45_ID 		= E1_XIDP45 
													AND P45.%notdel%
												)

					JOIN	%table:ZZT% ZZT ON	(		ZZT_FILIAL	= %xFilial:ZZT%
													AND	ZZT_ID 		= P45_IDZZT													
													AND	ZZT.%notdel%
												)

					WHERE 	E1_FILIAL	= %xFilial:SE1%
						AND E1_PREFIXO 	= %exp:cE1Pre%
						AND E1_NUM		= %exp:cE1Num%					
						AND SE1.%notdel%

				EndSQL

				if (cAliasSE1)->( !Eof() )

					lDup := fWaitRem(cXmlNum) //Avalia se o titulo esta em processo de cancelamento

					If lDup
						cMsgVld	+= 	"NUMERODOCUMENTOREFERENCIA: "+AllTrim(cXmlNum)+" Duplicidade na integração.|"
					Endif
				Endif

				(cAliasSE1)->( dbCloseArea() )
				
				//---				

				CT1->(DbSetOrder(1)) //CT1_FILIAL+CT1_CONTA
				CTT->(DbSetOrder(1)) //CTT_FILIAL+CTT_CUSTO
				CTH->(DbSetOrder(1)) //CTH_FILIAL+CTH_CLVL

				//VALIDAÇÃO DE DADOS CONTÁBEIS 
				For n_Ite := 1 to Len(::ContasAReceber:documentos[1]:AccountGL)
				
					//Dados para validação contábil
					cXmlRzCtb   := U_fGetConta(PadR( ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:contaRazaoContabilidadeGeral	,GetSX3Cache("CT1_CONTA"	,"X3_TAMANHO") ))					
					cXmlCcCtb	:= PadR( ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:centroCusto 								,GetSX3Cache("CTT_CUSTO"	,"X3_TAMANHO") )
					cXmlClCtb	:= PadR( ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:centroLucro								,GetSX3Cache("CTH_CLVL"		,"X3_TAMANHO") )

					//Validacao Conta Contabil
					If CT1->(DbSeek(xFilial("CT1")+cXmlRzCtb))
						//Validacao Centro de Custo
						If CT1->CT1_CCOBRG == "1" .And. Empty(cXmlCcCtb) //Centro de Custo
							cMsgVld	+= "CENTROCUSTO["+cValToChar(n_Ite)+"]: Não informado.|"
						ElseIf !Empty(cXmlCcCtb) .And. CTT->(!DbSeek(xFilial("CTT")+cXmlCcCtb))
							cMsgVld	+= "CENTROCUSTO["+cValToChar(n_Ite)+"]: "+AllTrim(cXmlCcCtb)+" Inválido.|"
						EndIf
						//Validacao Classe de Valor
						If CT1->CT1_CLOBRG == "1" .And. Empty(cXmlClCtb) //Classe de Valor
							cMsgVld	+= "CENTROLUCRO["+cValToChar(n_Ite)+"]: Não informado.|"
						ElseIf !Empty(cXmlClCtb) .And. CTH->(!DbSeek(xFilial("CTH")+cXmlClCtb))
							cMsgVld	+= "CENTROLUCRO["+cValToChar(n_Ite)+"]: "+AllTrim(cXmlClCtb)+" Inválido.|"
						EndIf
					Else
						cMsgVld	+= "CONTARAZAOCONTABILIDADEGERAL: "+AllTrim(cXmlClCtb)+" Inválido.|"
					EndIf
					//---

					//Valor Contabilização
					nXmlVlrRc	:= ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:montanteMoedaPagamento
					If ValType(nXmlVlrRc) <> "N"
						nXmlVlrRc := 0
					EndIf
					If nXmlVlrRc == 0
						cMsgVld	+= "ACCOUNTGL["+cValToChar(n_Ite)+"]: Valor não pode ser 0.|"
					EndIf
					//---		

					nTotGL	+= nXmlVlrRc

					//Monta Histórico consolidado [fase 1]
					AddHstCR( aHstCons, ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:TEXTOITEM, ::ContasAReceber:documentos[1]:DocumentHeader:chaveCabecalho1 )
					//------------------------------------

				Next
				//----------------	

				//VALIDAÇÃO DE DADOS CONTÁBEIS 
				For n_Ite := 1 to Len(::ContasAReceber:documentos[1]:AccountReceivable)																

					//Dados validação do Cliente
					cXmlCGCCl	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:NUMEROCLIENTE				,GetSX3Cache("A1_CGC"		,"X3_TAMANHO") )
					If !VldSA1( cXmlCGCCl	,@cMsgVld	,@cA1Nome 	)		//Validação Cliente								  						
						cMsgVld += "NUMEROCLIENTE: " + AllTrim(cXmlCGCCl) + " Não localizado.|"
					EndIf
					//---

					//Dados validação da condição da pagamento
					cXmlCndpg	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:formaDePagamento			,GetSX3Cache("E4_CODIGO"	,"X3_TAMANHO") )				
					//---					

					//Valor do título
					nXmlVlrRc	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:montanteMoedaPagamento
					If ValType(nXmlVlrRc) <> "N"
						nXmlVlrRc := 0
					EndIf
					If nXmlVlrRc == 0
						cMsgVld	+= "ACCOUNTRECEIVABLE["+cValToChar(n_Ite)+"]: Valor não pode ser 0.|"
					EndIf
					//---

					nTotGL		+= nXmlVlrRc

					//Dados validação contábil
					cXmlClCtb	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:centroLucro				,GetSX3Cache("CTH_CLVL"		,"X3_TAMANHO") )
					aDadosCtb	:= {}
					aAdd(aDadosCtb	, {cXmlClCtb	,"CTH"} )
					
					VldCtb( aDadosCtb	,@cMsgVld	,n_Ite 	)					
					//---	

					//Monta Histórico consolidado [fase 2]
					AddHstCR( aHstCons, ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:TEXTODOITEM, ::ContasAReceber:documentos[1]:DocumentHeader:chaveCabecalho1 )
					//------------

				Next
			

			Elseif cXmlMot == "2" .or. cXmlMot == "4"
				
				//Valida existência do título e situação do título
				SE1->( dbSetOrder(1) )	//E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO 

				nPos1		:= At( "/"	,Alltrim(cXmlNum) )
				cE1Num		:= PadR( Substr( Alltrim(cXmlNum)	,1				,( nPos1 - 1 )	)	,GetSX3Cache( "E1_NUM"		,"X3_TAMANHO") )
				cE1Pre		:= PadR( Substr( Alltrim(cXmlNum)	,(nPos1 + 1)					)	,GetSX3Cache( "E1_PREFIXO"	,"X3_TAMANHO") )

				cXmlCGCCl	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[1]:NUMEROCLIENTE				,GetSX3Cache("A1_CGC"		,"X3_TAMANHO") )	
				VldSA1( cXmlCGCCl	,@cMsgVld	,@cA1Nome 	)

				//Código especial deve ser o mesmo para todos os itens
				cXmlCodEsp	:= Alltrim( ::ContasAReceber:documentos[1]:AccountReceivable[1]:codigoDoRazaoEspecial )

				if cXmlCodEsp <> "F"

					For n_Ite := 1 to Len(::ContasAReceber:documentos[1]:AccountGL)

						//Dados xml
						cXmlNumAtr	:= ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:numeroAtribuicao							
						cXmlParcel	:= ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:numeroitemdocumentocontabilidade
						cXmlRzCtb   := U_fGetConta(PadR( ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:contaRazaoContabilidadeGeral	,GetSX3Cache("CT1_CONTA"	,"X3_TAMANHO") ))
						//---							
						
						cAliasZZU	:= GetNextAlias()

						BeginSQL Alias cAliasZZU

							SELECT 	ZZU.R_E_C_N_O_ AS RECZZU
							FROM 	%table:ZZU% ZZU
							WHERE 	ZZU_FILIAL 		= %xfilial:ZZU%
								AND	ZZU_CONTA		= %exp:cXmlRzCtb%
								AND ZZU.D_E_L_E_T_ 	= ' '

						EndSQL
						
						If (cAliasZZU)->( EoF() )
						
							(cAliasZZU)->( dbCloseArea() )
							Loop
							
						Else
							
							ZZU->( dbGoTo( (cAliasZZU)->RECZZU ) )
							cTpSE1	:= ZZU->ZZU_TIPOT		
							
						Endif

						(cAliasZZU)->( dbCloseArea() )

						aRetSE1	:= VldSE1(	cXmlEmp			,;
						  			 		cE1Pre 			,; 
											cE1Num  		,;
											cXmlParcel 		,;
											cTpSE1			 ;
										 )

						If aRetSE1[1]

							if !aRetSE1[2]
								cMsgVld	+= 	"TÍTULO: "+AllTrim(cE1Pre)+"-"+AllTrim(cE1Num)+"/"+AllTrim(cXmlParcel) + " baixado em " + DtoC( SE1->E1_BAIXA ) + ".|"
							Endif

						Else

							cMsgVld	+= 	"TÍTULO: "+AllTrim(cE1Pre)+"-"+AllTrim(cE1Num)+"/"+AllTrim(cXmlParcel) + " Não localizado.|"
						
						EndiF

						//Monta Histórico consolidado [fase 1]
						AddHstCR( aHstCons, ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:TEXTOITEM, ::ContasAReceber:documentos[1]:DocumentHeader:chaveCabecalho1 )
						//------------------------------------

					Next

				Else

					cXmlCGCCl	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[1]:NUMEROCLIENTE				,GetSX3Cache("A1_CGC"		,"X3_TAMANHO") )						
					VldSA1( cXmlCGCCl	,@cMsgVld	,@cA1Nome 	)

					For n_Ite := 1 to Len(::ContasAReceber:documentos[1]:AccountReceivable)	

						cTpSE1 	:= "NF"

						//Dados xml
						cXmlNumAtr	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:numeroAtribuicao							
						cXmlParcel	:= PadR( Substr( Alltrim( cXmlNumAtr )	,At("-", cXmlNumAtr)+1 )							,GetSX3Cache("E1_PARCELA"	,"X3_TAMANHO") )
						//---	
							
						aRetSE1	:= VldSE1(	cXmlEmp			,;
						  			 		cE1Pre 			,; 
											cE1Num  		,;
											cXmlParcel 		,;
											cTpSE1			 ;
										 )

						If aRetSE1[1]

							if !aRetSE1[2]
								cMsgVld	+= 	"TÍTULO: "+AllTrim(cE1Pre)+"-"+AllTrim(cE1Num)+"/"+AllTrim(cXmlParcel) + " baixado em " + DtoC( SE1->E1_BAIXA ) + ".|"
							Endif

						Else
							
							cMsgVld	+= 	"TÍTULO: "+AllTrim(cE1Pre)+"-"+AllTrim(cE1Num)+"/"+AllTrim(cXmlParcel) + " Não localizado.|"
							
						EndiF

						//Monta Histórico consolidado [fase 2]
						AddHstCR( aHstCons, ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:TEXTODOITEM, ::ContasAReceber:documentos[1]:DocumentHeader:chaveCabecalho1 )
						//------------

					Next

				Endif
				//----------------	

			Endif

		Endif

		if nTotGL <> 0	.and. cXmlCodEsp <> "F" .and. ( cXmlMot <> "2" .or. cXmlMot <> "4" )
			cMsgVld	+= "ACCOUNTGL: Diferença de valor = (" + cValtochar(nTotGL) +").|"
		Endif

		If Right(cMsgVld,1) == "|"
			cMsgVld := Left(cMsgVld,Len(cMsgVld)-1)
		EndIf

		if (lError := !Empty(cMsgVld))
			cMsgRec	:= StampFSW() + "Falha no recebimento: " + CRLF + StrTran(cMsgVld,"|",CRLF)			
			cMsgUlt	:= PadR(StampFSW() +  "Falha no recebimento: " + cMsgVld, GetSX3Cache("ZZT_MSGULT","X3_TAMANHO"))
			cStaRet	:= "9"
		Else	
			cMsgRec	:= StampFSW() + "Dados Recebidos com sucesso" + " [NUMERODOCUMENTOREFERENCIA - " + cXmlNum + "]" 
			cMsgUlt := PadR(cMsgRec, GetSX3Cache("ZZT_MSGULT","X3_TAMANHO"))
			cStaRet	:= "1"
		Endif

		cDtEmisSE1	:= StrTran( ::ContasAReceber:documentos[1]:AccountReceivable[1]:databaseparacalculovencimento	,'-'	,''									)

		//Monta Histórico consolidado [fase 3]			
		For n_Lin := 1 to Len( aHstCons )

			cHistCons	+= aHstCons[n_Lin] + " | "
			
		Next
		//----

		Begin Transaction							
			
			cIDZZT		:= FWUUIDV4()

			//Dados OK - Grava Cabeçalho
			RecLock("ZZT",.T.)
				ZZT->ZZT_FILIAL	:= xFilial("ZZT") //cXmlEmp
				ZZT->ZZT_ID		:= cIDZZT
				ZZT->ZZT_FIL	:= cXmlFil
				ZZT->ZZT_EMP   	:= cXmlEmp
				ZZT->ZZT_DIVIS 	:= cXmlDiv
				ZZT->ZZT_DATA	:= StoD( cXmlDat )
				ZZT->ZZT_HORA	:= cXmlHor
				ZZT->ZZT_IDLOTE := cXmlLot
				ZZT->ZZT_NUMDOC	:= cXmlNum							
				ZZT->ZZT_TPDOC	:= ::ContasAReceber:documentos[1]:DocumentHeader:tipoDocumento
				ZZT->ZZT_DTLANC	:= StoD(StrTran(::ContasAReceber:documentos[1]:DocumentHeader:dataLancamentoDocumento,'-',''))
				ZZT->ZZT_HIST	:= cA1Nome
				ZZT->ZZT_HIST1	:= ::ContasAReceber:documentos[1]:DocumentHeader:chaveCabecalho1
				ZZT->ZZT_HIST2	:= SubStr(cHistCons, 1, GetSX3Cache("ZZT_HIST2","X3_TAMANHO"))
				ZZT->ZZT_CGC	:= PadR(::ContasAReceber:documentos[1]:AccountReceivable[1]:NUMEROCLIENTE, GetSX3Cache("ZZT_CGC","X3_TAMANHO"))
				ZZT->ZZT_ORIGEM := "SE1"								
				ZZT->ZZT_MSGREC	:= cMsgRec
				ZZT->ZZT_DATREC	:= date()
				ZZT->ZZT_HORREC	:= time()		
				ZZT->ZZT_MSGULT := cMsgUlt	

				//Status 
				ZZT->ZZT_MOTOPE := cXmlMot								
				ZZT->ZZT_STATUS	:= Iif( cStaRet == "1"	,"A"	,"0" )
				ZZT->ZZT_STAREC	:= cStaRet		
				ZZT->ZZT_STAPRC	:= "0"					
				//--------------------

			ZZT->( MsUnlock() )				

			//Laço Contábil - TpLin == 1
			For n_Ite := 1 to Len(::ContasAReceber:documentos[1]:AccountGL)

				//Dados para validação contábil
				cXmlRzCtb   := U_fGetConta(PadR( ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:contaRazaoContabilidadeGeral	,GetSX3Cache("CT1_CONTA"	,"X3_TAMANHO") ))
				cXmlCcCtb	:= PadR( ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:centroCusto 								,GetSX3Cache("CTT_CUSTO"	,"X3_TAMANHO") )
				cXmlClCtb	:= PadR( ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:centroLucro								,GetSX3Cache("CTH_CLVL"		,"X3_TAMANHO") )
				//---

				//Valor Contabilização
				nXmlVlrRc	:= ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:montanteMoedaPagamento
				If ValType(nXmlVlrRc) <> "N"
					nXmlVlrRc := 0
				EndIf
				//---		

				//Número de Atribuição
				cXmlNumAtr	:= ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:numeroAtribuicao							
				cXmlParcel	:= ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:numeroitemdocumentocontabilidade
				//---	

				cIDP45		:= FWUUIDV4()	//ID único por linha integrada

				//Dados OK - Grava Item Tipo 1 [Linhas Contábeis]
				RecLock("P45",.T.)
					P45->P45_FILIAL	:= xFilial("P45") //cXmlEmp
					P45->P45_ID		:= cIDP45
					P45->P45_IDZZT	:= cIDZZT	
					P45->P45_FIL	:= cXmlFil
					P45->P45_EMP   	:= cXmlEmp
					P45->P45_DIVIS 	:= cXmlDiv
					P45->P45_DATA	:= StoD( cXmlDat )
					P45->P45_HORA	:= cXmlHor
					P45->P45_NUMDOC	:= cXmlNum
					P45->P45_TPLIN  := "1"														
					P45->P45_TPDOC	:= ::ContasAReceber:documentos[1]:DocumentHeader:tipoDocumento 
					P45->P45_VEND	:= ::ContasAReceber:documentos[1]:DocumentHeader:textoCabecalhoDocumento 
					P45->P45_DTLANC	:= StoD( cDtEmisSE1 )
					P45->P45_CHASSI	:= ::ContasAReceber:documentos[1]:DocumentHeader:chaveCabecalho1
					P45->P45_CTBRAZ	:= cXmlRzCtb
					P45->P45_CUSTO 	:= cXmlCcCtb
					P45->P45_CLUCRO	:= cXmlClCtb
					P45->P45_HIST	:= ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:textoItem
					P45->P45_HSTCNS	:= cHistCons
					P45->P45_NUMATR	:= cXmlNumAtr
					P45->P45_VLRPAG	:= nXmlVlrRc
					P45->P45_VALDES	:= ::ContasAReceber:documentos[1]:AccountGL[n_Ite]:montanteDescontoMoedaTipoMoeda
					P45->P45_PARCEL	:= cXmlParcel
					P45->P45_VENC	:= StoD( cXmlDat ) 


					//Localiza dados na ZZU
					cAliasZZU	:= GetNextAlias()

					BeginSQL Alias cAliasZZU

						SELECT 	ZZU_TIPO
						FROM 	%table:ZZU% ZZU
						WHERE 	ZZU_FILIAL 		= %xfilial:ZZU%
							AND	ZZU_CONTA		= %exp:cXmlRzCtb%
							AND ZZU.%notdel%

					EndSQL

					If (cAliasZZU)->( !EoF() )


						P45->P45_TIPO	:= (cAliasZZU)->ZZU_TIPO

					Endif					
					(cAliasZZU)->( dbCloseArea() )

					P45->P45_ORIGEM	:= "CTRCBP45"
					P45->P45_EMPORI	:= cEmpAnt
					P45->P45_FILORI	:= cFilAnt
					
					//Controle de Status
					P45->P45_STATUS := Iif( cStaRet == "1"	,"A"	,"0" )
					P45->P45_STAPRC := "0"
					P45->P45_STAREC	:= cStaRet 
					P45->P45_STARET := "0"	
					//---

					//Controle de Recebimento
					P45->P45_DATREC	:= date()
					P45->P45_HORREC	:= time()	
					P45->P45_MSGREC	:= cMsgRec
					//---

				P45->( MsUnlock() )

			Next
			//----------------				

			//Dados OK - Grava Item Tipo 2 [Títulos]
			For n_Ite := 1 to Len(::ContasAReceber:documentos[1]:AccountReceivable)							
			
				//Dados para validação contábil
				cXmlClCtb	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:centroLucro				,GetSX3Cache("CTH_CLVL"		,"X3_TAMANHO") )
				aDadosCtb	:= {}				
				//---	

				//Dados para validação do Cliente
				cXmlCGCCl	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:NUMEROCLIENTE				,GetSX3Cache("A1_CGC"		,"X3_TAMANHO") )
				//---

				//Dados para validação da condição da pagamento
				cXmlCndpg	:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:formaDePagamento			,GetSX3Cache("E4_CODIGO"	,"X3_TAMANHO") )
				//---

				//Validação do Banco
				cXmlBco		:= PadR( ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:chaveBreveUmBancoDaEmpresa	,GetSX3Cache("A6_COD"		,"X3_TAMANHO") )													
				//---

				//Número de Atribuição
				cXmlNumAtr	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:numeroAtribuicao
				cXmlParcel	:= Substr( Alltrim( cXmlNumAtr )	,At("-", cXmlNumAtr)+1 )
				//---	

				//Valor do título
				nXmlVlrRc	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:montanteMoedaPagamento
				If ValType(nXmlVlrRc) <> "N"
					nXmlVlrRc := 0
				EndIf
				//---											

				nDiasDes	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:diasdedesconto1

				cXmlDtBs	:= StrTran( ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:databaseparacalculovencimento	,'-'	,''									)			
							
				cIDP45 := FWUUIDV4()
				
				RecLock("P45",.T.)
					P45->P45_FILIAL	:= xFilial("P45") //cXmlEmp
					P45->P45_ID		:= cIDP45
					P45->P45_IDZZT	:= cIDZZT
					P45->P45_FIL	:= cXmlFil
					P45->P45_EMP   	:= cXmlEmp
					P45->P45_DIVIS 	:= cXmlDiv
					P45->P45_DATA	:= StoD( cXmlDat )
					P45->P45_HORA	:= cXmlHor
					P45->P45_NUMDOC	:= cXmlNum
					P45->P45_TPLIN  := "2"								
					P45->P45_TPDOC	:= ::ContasAReceber:documentos[1]:DocumentHeader:tipoDocumento 
					P45->P45_DTLANC	:= StoD( cDtEmisSE1 )
					P45->P45_CHAVER	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:chaveReferenciaItemDocumento 
					P45->P45_DTBASE	:= StoD(StrTran(::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:dataBaseParaCalculoVencimento,'-','')) 
					P45->P45_BANCO 	:= cXmlBco
					P45->P45_TIPO  	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:codigoBancoCentral
					P45->P45_IDEXTE	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:idExterno 
				//	P45->P45_CTBRAZ	:= ""
				//	P45->P45_CUSTO 	:= ""
					P45->P45_CLUCRO	:= cXmlClCtb
					P45->P45_VLRPAG	:= nXmlVlrRc
					P45->P45_VALDES	:= (::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:montanteDescontoMoedaTipoMoeda)
					P45->P45_HIST	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:TEXTODOITEM
					P45->P45_HSTCNS := cHistCons 
					P45->P45_CGC	:= cXmlCGCCl
					P45->P45_CODESP := cXmlCodEsp
					P45->P45_CODPG  := cXmlCndpg
					P45->P45_PARCEL	:= cXmlParcel											
					P45->P45_NUMATR	:= cXmlNumAtr
					P45->P45_DIAS	:= cValToChar(nDiasDes)
					P45->P45_VENC	:= StoD( cXmlDtBs ) + nDiasDes
					P45->P45_VEND	:= ::ContasAReceber:documentos[1]:DocumentHeader:textoCabecalhoDocumento 

					//Quando Código Especial <> "F" [Placa/Chassi deve buscar da P45 Código especial = "F"]
					if Empty( cP45Placa )
						P45->P45_PLACA	:= ::ContasAReceber:documentos[1]:AccountReceivable[n_Ite]:chaveReferenciaParceiroNegocios1	
					Else
						P45->P45_PLACA	:= cP45Placa
					Endif

					if Empty( cP45Chass )						
						P45->P45_CHASSI	:= ::ContasAReceber:documentos[1]:DocumentHeader:chaveCabecalho1
					Else
						P45->P45_CHASSI	:= cP45Chass
					Endif

					P45->P45_ORIGEM	:= "CTRCBP45"

					P45->P45_EMPORI	:= cEmpAnt
					P45->P45_FILORI	:= cFilAnt
			
					//Controle de Status
					P45->P45_STATUS := Iif( cStaRet == "1"	,"A"	,"0" )	
					P45->P45_STAPRC := "0"
					P45->P45_STAREC	:= cStaRet
					P45->P45_STARET := "0"						
					//---

					//Controle de Recebimento
					P45->P45_DATREC	:= date()
					P45->P45_HORREC	:= time() 	
					P45->P45_MSGREC	:= cMsgRec
					//---

				P45->( MsUnlock() )
				
			Next
			//---				

		End Transaction

	End Sequence

	ErrorBlock( bErro )	//Fim do Controle de Erro

	If !Empty(cCtrlErr) 
		
		//Erro de Execução 
        Help(	NIL											,;  
                NIL											,;
                "WS_Dealernet-CriaDocumento"	            ,;
                NIL											,; 
                cCtrlErr						            ,;
                1											,;	 
                0											,;
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                {"Contate o administrador Protheus"}	     ;
            )    

		//Log em console
		FwLogMsg(	"FATAL"									,;		//cSeverity
					NIL										,;		//cTransactionId
					"WS_Dealernet-CriaDocumento"	  		,; 		//cGroup
					"WS_Dealernet-CriaDocumento" 	  		,;		//cCategory
					""										,;		//cStep
					""										,;		//cMsgId
					cCtrlErr								,;		//cMessage
					0										,;		//nMensure
					0										,; 		//nElapseTime
					{}		 								 ;		//aMessage
				)    

		cStaRet	:= "9"	
		cMsgVld	:= StampFSW() + "ERRO FATAL" + cCtrlErr 

	Endif	
	
	::oRet:status 	:= cStaRet 
	::oRet:mensagem	:= IIf(cStaRet=="1",cMsgRec,cMsgVld)

Return(.T.)
/*/{Protheus.doc} CriaDocumentoP
			EndPoint - CriaDocumentoP

			Contas a Pagar

@type       EndPoint
@author     Alexandre Caetano
@since      03/09/2025
@history	23/03/2026,	Plinio Ribeiro,	Validacao Empresa, Filial e Divisao
@version 	12.1.2410
@project	CAOA
/*/
WSMETHOD CriaDocumentoP WSRECEIVE ContasAPagar WSSEND oRet WSSERVICE WSDEALERNET

	Local aAccCtb		As Array
	Local aDatCtb		As Array
	Local aXmlCtb		As Array

	Local cCtrlErr		As Character
	Local cNroCGC		As Character
	Local cNomeFor		As Character
	Local cMsgRet		As Character
	Local cStsRet		As Character
	Local cIDP19		As Character

	Local bErro			As CodeBlock
	Local lError		As Logical

	Local cXmlEmp		As Character
	Local cXmlFil		As Character
	Local cXmlDiv		As Character
	Local cXmlNum		As Character
	Local cXmlTip		As Character
	Local cXmlDat		As Character
	Local cXmlHor		As Character
	Local cXmlLan		As Character
	Local cXmlLot		As Character
	Local cXmlAux		As Character

	Local nXmlVlr		As Numeric
	Local nTotCtb		As Numeric
	Local nTotFin		As Numeric
	Local n_Ite 		As Numeric
	Local n_Xml			As Numeric

	cNroCGC		:= ""
	cNomeFor	:= ""
	cMsgRet		:= ""
	cStsRet		:= ""

	nTotCtb		:= 0
	nTotFin		:= 0

	cCtrlErr	:= ""
	bErro		:= ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução

	BEGIN SEQUENCE

		//Validacao do Objeto XML
		//If (lError := ValType(oObjTmp) <> "O" .Or. oObjTmp:RealName <> "CRIADOCUMENTOP")
		//	cMsgRet	:= StampFSW() + "Falha no recebimento do XML|CRIADOCUMENTOP: Inválido."
		//	BREAK
		//EndIf

		//Validacao Layout Tag DOCUMENTOS
		If (lError := Len(::ContasAPagar:documentos) < 1 .Or. Len(::ContasAPagar:documentos) > 34)
			cMsgRet	:= StampFSW() + "Falha no recebimento - IDLOTE: " + AllTrim(::ContasAPagar:idLote) + "|DOCUMENTOS: Inválido."
			BREAK
		EndIF

		//DOCUMENTHEADER
		cXmlEmp	:= AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:empresa)
		cXmlFil	:= AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:filial)
		cXmlDiv	:= AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:divisao)
		cXmlNum	:= AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:numeroDocumentoReferencia)
		cXmlTip	:= AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:tipoDocumento)
		cXmlLan	:= AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:dataDocumento)
		cXmlDat	:= AllTrim(::ContasAPagar:Data)
		cXmlHor	:= AllTrim(::ContasAPagar:Hora)
		cXmlLot	:= AllTrim(::ContasAPagar:idLote)
		
		//Validacao Empresa, Filial e Divisao
		If (lError := !ValidSM0(cXmlEmp, cXmlFil, cXmlDiv, @cMsgRet))
			cMsgRet	:= StampFSW() + "Falha no recebimento - NUMERODOCUMENTOREFERENCIA: " + cXmlNum + "|" + cMsgRet
			BREAK
		EndIf

		cXmlEmp	:= PadR(cXmlEmp	,GetSX3Cache("P19_EMP"		,"X3_TAMANHO"))
		cXmlFil	:= PadR(cXmlFil	,GetSX3Cache("P19_FIL"		,"X3_TAMANHO"))
		cXmlDiv	:= PadR(cXmlDiv	,GetSX3Cache("P19_DIVIS"	,"X3_TAMANHO"))
		cXmlNum	:= PadR(cXmlNum	,GetSX3Cache("P19_NUMDOC"	,"X3_TAMANHO"))
		cXmlTip	:= PadR(cXmlTip	,GetSX3Cache("ED_XTIPO"		,"X3_TAMANHO"))
		cXmlLot	:= PadR(cXmlLot	,GetSX3Cache("P19_IDLOTE"	,"X3_TAMANHO"))
		cXmlDat	:= StrTran(cXmlDat,'-','')
		cXmlLan	:= StrTran(cXmlLan,'-','')

		//Validacao do Motivo da Operacao (1=Incluir;2=Cancelar)
		cXmlAux := AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:motivoOperacao)
		If !("|"+cXmlAux+"|" $ "|1|2|")
			cMsgRet	+= "MOTIVOOPERACAO: " + cXmlAux + " Inválido.|"
		EndIf

		//Verifica se já foi enviado ao Protheus
		P19->(DbSetOrder(1)) //P19_FILIAL+P19_IDLOTE+P19_EMP+P19_FIL+P19_DIVIS
		P19->(DbSeek(xFilial("P19")+cXmlLot+cXmlEmp+cXmlFil+cXmlDiv))
		While P19->(!Eof()) .And. P19->(P19_FILIAL+P19_IDLOTE+P19_EMP+P19_FIL+P19_DIVIS) == xFilial("P19")+cXmlLot+cXmlEmp+cXmlFil+cXmlDiv
			If P19->P19_STAREC == "1" .And. AllTrim(P19->P19_MOTOPR) == cXmlAux
				cMsgRet	+= 	"IDLOTE: "+AllTrim(cXmlLot)+" Duplicidade na integração.|"
				Exit
			EndIf
			P19->(DbSkip())
		End

		//Validacao da Natureza Tipo CAOA - ED_USO (0=Livre; 1=Contas a receber; 2=Contas a pagar; 3=Mov. Bancario)
		If Empty(cXmlTip)
			cMsgRet	+= "TIPODOCUMENTO: Não informado.|"
		ElseIf AllTrim(cXmlTip) == "WZ"	//PCCRFO - 26/10/2026 - Chamado 000909
			cMsgRet	+= "TIPODOCUMENTO: WZ Inválido.|"
		Else
			cXmlAux	:= "SELECT ISNULL(ED_CODIGO,'') AS CODSED FROM " +RetSqlName("SED") + " "
			cXmlAux	+= "WHERE D_E_L_E_T_ = ? AND ED_FILIAL = ? AND ED_XTIPO = ? AND ED_MSBLQL <> ? AND ED_USO IN (?,?)"
			If Empty(MPSysExecScalar(ChangeQuery(cXmlAux),"CODSED",{' ',xFilial("SED"),cXmlTip,'1','0','2'}))
				cMsgRet	+= "TIPODOCUMENTO: " + AllTrim(cXmlTip) + " Inválido.|"
			EndIf
		EndIf

		//Validacao do Periodo Contabil - CTG_STATUS (1=Aberto;2=Fechado;3=Transportado;4=Bloqueado)
		cXmlAux	:= "SELECT CTG_STATUS AS STATUS FROM " + RetsqlName("CTG") + " "
		cXmlAux	+= "WHERE D_E_L_E_T_ = ? AND CTG_FILIAL = ? AND CTG_DTINI <= ? AND CTG_DTFIM >= ?"
		If MpSysExecScalar(ChangeQuery(cXmlAux),"STATUS",{' ',xFilial("CTG"),cXmlDat,cXmlDat}) <> "1"
			cMsgRet	+= "DATADOCUMENTO: " + DTOC(STOD(cXmlDat)) + " Período Contábil inválido.|"
			cStsRet := "5"	//Período Contábil Fechado
		EndIf

		//Validações Layout do XML
		If Len(::ContasAPagar:documentos[1]:AccountGL) < 1		
			cMsgRet	+= "ACCOUNTGL: Não encontrado.|" 
		EndIf		
		If Len(::ContasAPagar:documentos[1]:AccountPayable) < 1 			
			cMsgRet	+= "ACCOUNTPAYABLE: Não encontrado.|"
		EndIf

		aXmlCtb := {}

		CT1->(DbSetOrder(1)) //CT1_FILIAL+CT1_CONTA
		CTT->(DbSetOrder(1)) //CTT_FILIAL+CTT_CUSTO
		CTH->(DbSetOrder(1)) //CTH_FILIAL+CTH_CLVL
		P52->(DbSetOrder(1)) //P52_FILIAL+P52_CCUSTO+P52_CVALOR

		aDatCtb := {}

		//Validações Contábil - ACCOUNTGL
		For n_Ite := 1 To Len(::ContasAPagar:documentos[1]:AccountGL)
			
			//Dados para validação contábil
			aAdd(aDatCtb, {	PadR(::ContasAPagar:documentos[1]:AccountGL[n_Ite]:contaRazaoContabilidadeGeral	,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))	,	;
							PadR(::ContasAPagar:documentos[1]:AccountGL[n_Ite]:centroCusto					,GetSX3Cache("CTT_CUSTO","X3_TAMANHO"))	,	;
							PadR(::ContasAPagar:documentos[1]:AccountGL[n_Ite]:centroLucro					,GetSX3Cache("CTH_CLVL" ,"X3_TAMANHO")) }	)

			//Validacao Conta Contabil
			If CT1->(DbSeek(xFilial("CT1")+aDatCtb[n_Ite][1]))

				//Validacao Centro de Custo
				If CT1->CT1_CCOBRG == "1" .And. Empty(aDatCtb[n_Ite][2]) //Centro de Custo
					cMsgRet	+= "CENTROCUSTO["+cValToChar(n_Ite)+"]: Não informado.|"
				ElseIf !Empty(aDatCtb[n_Ite][2]) .And. CTT->(!DbSeek(xFilial("CTT")+aDatCtb[n_Ite][2]))
					cMsgRet	+= "CENTROCUSTO["+cValToChar(n_Ite)+"]: "+AllTrim(aDatCtb[n_Ite][2])+" Inválido.|"
				EndIf

				//DePara - Classe de Valor
				If CT1->CT1_CLOBRG == "1" .And. !Empty(aDatCtb[n_Ite][2]) .And. Empty(aDatCtb[n_Ite][3]) 
					If P52->(DbSeek(xFilial("P52")+aDatCtb[n_Ite][2]))
						aDatCtb[n_Ite][3] := P52->P52_CVALOR
						If P52->P52_MSBLQL <> "2"
							cMsgRet	+= "CENTROLUCRO["+cValToChar(n_Ite)+"]: "+AllTrim(aDatCtb[n_Ite][3])+" Bloqueado.|"
						EndIf
					EndIf
				EndIf

				//Validacao Classe de Valor
				If CT1->CT1_CLOBRG == "1" .And. Empty(aDatCtb[n_Ite][3]) //Classe de Valor
					cMsgRet	+= "CENTROLUCRO["+cValToChar(n_Ite)+"]: Não informado.|"
				ElseIf !Empty(aDatCtb[n_Ite][3]) .And. CTH->(!DbSeek(xFilial("CTH")+aDatCtb[n_Ite][3]))
					cMsgRet	+= "CENTROLUCRO["+cValToChar(n_Ite)+"]: "+AllTrim(aDatCtb[n_Ite][3])+" Inválido.|"
				EndIf

			Else
				cMsgRet	+= "CONTARAZAOCONTABILIDADEGERAL: "+AllTrim(aDatCtb[n_Ite][1])+" Inválido.|"
			EndIf

			//Validacao Valor do título
			nXmlVlr	:= ::ContasAPagar:documentos[1]:AccountGL[n_Ite]:montanteMoedaPagamento			
			If ValType(nXmlVlr) <> "N"
				nXmlVlr := 0
			EndIf
			If nXmlVlr == 0
				cMsgRet	+= "MONTANTEMOEDAPAGAMENTO["+cValToChar(n_Ite)+"]: Valor não pode ser 0.|"
			EndIf

			nTotCtb += nXmlVlr
			
		Next

		//Dados para gravação do contábil
		aAdd(aXmlCtb,aDatCtb)

		//Validações Contábil - Tipo do Documento 'WZ'
		If ValType(oObjTmp) == "O" .And. oObjTmp:RealName == "CRIADOCUMENTOP" .And. ValType(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P) == "A"

			For n_Xml := 2 To Len(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P)

				//Validacao do Tipo do Documento
				If (cXmlAux	:= AllTrim(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_DocumentHeader:_tipoDocumento:Text)) <> "WZ"
					cMsgRet	+= "TIPODOCUMENTO["+cValToChar(n_Xml)+"]: " + AllTrim(cXmlAux) + " Inválido.|"
				EndIf
				If n_Xml > 34
					cMsgRet	+= "TIPODOCUMENTO["+cValToChar(n_Xml)+"]: " + AllTrim(cXmlAux) + " Limite excedido.|"
				EndIf

				aDatCtb := {}

				If ValType(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_AccountGL) == "A"
					aAccCtb	:= oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_AccountGL
				ElseIf ValType(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_AccountGL:_sAccountGL) == "A"
					aAccCtb	:= oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_AccountGL:_sAccountGL
				Else
					aAccCtb	:= {}
				EndIf

				//Validações Contábil - ACCOUNTGL
				For n_Ite := 1 To Len(aAccCtb)
					
					//Dados para validação contábil
					aAdd(aDatCtb, {	PadR(aAccCtb[n_Ite]:_contaRazaoContabilidadeGeral:Text	,GetSX3Cache("CT1_CONTA","X3_TAMANHO")),	;
									PadR(aAccCtb[n_Ite]:_centroCusto:Text					,GetSX3Cache("CTT_CUSTO","X3_TAMANHO")),	;
									PadR(aAccCtb[n_Ite]:_centroLucro:Text					,GetSX3Cache("CTH_CLVL" ,"X3_TAMANHO")) }	)


					//Validacao Conta Contabil
					If CT1->(DbSeek(xFilial("CT1")+aDatCtb[n_Ite][1]))

						//Validacao Centro de Custo
						If CT1->CT1_CCOBRG == "1" .And. Empty(aDatCtb[n_Ite][2]) //Centro de Custo
							cMsgRet	+= "CENTROCUSTO["+cValToChar(n_Ite)+"]: Não informado.|"
						ElseIf !Empty(aDatCtb[n_Ite][2]) .And. CTT->(!DbSeek(xFilial("CTT")+aDatCtb[n_Ite][2]))
							cMsgRet	+= "CENTROCUSTO["+cValToChar(n_Ite)+"]: "+AllTrim(aDatCtb[n_Ite][2])+" Inválido.|"
						EndIf

						//DePara - Classe de Valor
						If CT1->CT1_CLOBRG == "1" .And. !Empty(aDatCtb[n_Ite][2]) .And. Empty(aDatCtb[n_Ite][3]) 
							If P52->(DbSeek(xFilial("P52")+aDatCtb[n_Ite][2]))
								aDatCtb[n_Ite][3] := P52->P52_CVALOR
								If P52->P52_MSBLQL <> "2"
									cMsgRet	+= "CENTROLUCRO["+cValToChar(n_Ite)+"]: "+AllTrim(aDatCtb[n_Ite][3])+" Bloqueado.|"
								EndIf
							EndIf
						EndIf

						//Validacao Classe de Valor
						If CT1->CT1_CLOBRG == "1" .And. Empty(aDatCtb[n_Ite][3]) //Classe de Valor
							cMsgRet	+= "CENTROLUCRO["+cValToChar(n_Ite)+"]: Não informado.|"
						ElseIf !Empty(aDatCtb[n_Ite][3]) .And. CTH->(!DbSeek(xFilial("CTH")+aDatCtb[n_Ite][3]))
							cMsgRet	+= "CENTROLUCRO["+cValToChar(n_Ite)+"]: "+AllTrim(aDatCtb[n_Ite][3])+" Inválido.|"
						EndIf

					Else
						cMsgRet	+= "CONTARAZAOCONTABILIDADEGERAL: "+AllTrim(aDatCtb[n_Ite][1])+" Inválido.|"
					EndIf

					//Validacao Valor do título
					nXmlVlr	:= Val(aAccCtb[n_Ite]:_montanteMoedaPagamento:Text)
					If ValType(nXmlVlr) <> "N"
						nXmlVlr := 0
					EndIf
					If nXmlVlr == 0
						cMsgRet	+= "MONTANTEMOEDAPAGAMENTO["+cValToChar(n_Ite)+"]: Valor não pode ser 0.|"
					EndIf

					nTotCtb += nXmlVlr
					
				Next

				//Dados para gravação do contábil
				aAdd(aXmlCtb,aDatCtb)

			Next

		EndIf

		//Validações Financeiro - ACCOUNTPAYABLE
		SA2->(DbSetOrder(3)) //A2_FILIAL + A2_CGC

		For n_Ite := 1 To Len(::ContasAPagar:documentos[1]:AccountPayable)
		
			//Validacao do Fornecedor
			cXmlAux	:= PadR(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:numeroContaFornecedor,GetSX3Cache("A2_CGC","X3_TAMANHO"))
			If Empty(cNroCGC)
				cNroCGC	:= cXmlAux
				If SA2->(!DbSeek(xFilial("SA2")+cXmlAux))
					cMsgRet	+= "NUMEROCONTAFORNECEDOR: " + AllTrim(cXmlAux)+ " Não localizado.|"
				Else
					cNomeFor := SA2->A2_NOME
				EndIf
			ElseIf cNroCGC <> cXmlAux
				cMsgRet	+= "NUMEROCONTAFORNECEDOR: " + AllTrim(cXmlAux) + " Inválido.|"
			EndIf

			//Validacao Valor do título
			nXmlVlr := ::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:montanteMoedaPagamento
			If ValType(nXmlVlr) <> "N"
				nXmlVlr := 0
			EndIf
			If nXmlVlr == 0
				cMsgRet	+= "ACCOUNTPAYABLE["+cValToChar(n_Ite)+"]: Valor não pode ser 0.|"
			EndIf								

			nTotFin += nXmlVlr
			
		Next

		//Validacao do CPF/CNPJ do Fornecedor
		If Empty(cNroCGC)
			cMsgRet	+= "NUMEROCONTAFORNECEDOR: Não informado.|"
		EndIf

		//Validacao Totais Financeiros x Contábeis
		If Abs(nTotCtb) <> Abs(nTotFin)
			cMsgRet	+= "ACCOUNTPAYABLE: "+AllTrim(Transform(Abs(nTotFin),"@E 999,999,999.99"))+" ACCOUNTGL: "+AllTrim(Transform(Abs(nTotCtb),"@E 999,999,999.99"))+" Valores divergentes.|"
		EndIf 

		If Right(cMsgRet,1) == "|"
			cMsgRet := Left(cMsgRet,Len(cMsgRet)-1)
		EndIf

		If !(lError := !Empty(cMsgRet))
			cMsgRet	:= StampFSW() + "Dados Recebidos com sucesso - NUMERODOCUMENTOREFERENCIA: " + AllTrim(cXmlNum)
		Else
			cMsgRet	:= StampFSW() + "Falha no recebimento - NUMERODOCUMENTOREFERENCIA: " + AllTrim(cXmlNum) + "|" + cMsgRet
		EndIf

		Begin Transaction
							
			cIDP19	:= FWUUIDV4()

			RecLock("P19",.T.)
				P19->P19_FILIAL	:= xFilial("P19")
				P19->P19_IDLOTE	:= cXmlLot
				P19->P19_EMP   	:= cXmlEmp
				P19->P19_DIVIS 	:= cXmlDiv
				P19->P19_FIL	:= cXmlFil
				P19->P19_NUMDOC	:= cXmlNum
				P19->P19_TPDOC	:= cXmlTip
				P19->P19_DATA	:= STOD(cXmlDat)
				P19->P19_HORA	:= cXmlHor
				P19->P19_DTLANC	:= STOD(cXmlLan)
				P19->P19_HIST  	:= AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:textoCabecalhoDocumento)
				P19->P19_HIST1  := AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:chaveCabecalho1)
				P19->P19_HIST2  := AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:chaveCabecalho2)
				P19->P19_MOTOPR	:= AllTrim(::ContasAPagar:documentos[1]:DocumentHeader:motivoOperacao)
				P19->P19_CGC	:= cNroCGC
				P19->P19_NOME	:= cNomeFor
				P19->P19_ID		:= cIDP19
				P19->P19_MSGREC	:= StrTran(cMsgRet,"|",CRLF)
				P19->P19_DATREC	:= Date()
				P19->P19_HORREC	:= Time()
				P19->P19_STAREC	:= IIf(!lError,"1","9")	//1=Recebido com sucesso;9=Falha no Recebimento
				P19->P19_STATUS := IIf(!lError,"1","9")	//1=Aguardando Processamento;9=Processamento Cancelado
			P19->(MsUnlock())

			//Grava Dados Contábeis - Tipo = 1
			For n_Ite := 1 to Len(::ContasAPagar:documentos[1]:AccountGL)

				nXmlVlr	:= ::ContasAPagar:documentos[1]:AccountGL[n_Ite]:montanteMoedaPagamento
				If ValType(nXmlVlr) <> "N"
					nXmlVlr := 0
				EndIf

				RecLock("P20",.T.)
					P20->P20_FILIAL	:= xFilial("P20")
					P20->P20_HIST	:= AllTrim(::ContasAPagar:documentos[1]:AccountGL[n_Ite]:textoItem)
					P20->P20_ITEMCT	:= AllTrim(::ContasAPagar:documentos[1]:AccountGL[n_Ite]:numeroItemDocumentoContabilidade)
					P20->P20_NUMATR	:= AllTrim(::ContasAPagar:documentos[1]:AccountGL[n_Ite]:numeroAtribuicao)
					P20->P20_NUMORD := AllTrim(::ContasAPagar:documentos[1]:AccountGL[n_Ite]:numeroOrdem)
					P20->P20_SEGMEN := AllTrim(::ContasAPagar:documentos[1]:AccountGL[n_Ite]:segmento)
					P20->P20_CTBRAZ	:= aXmlCtb[1][n_Ite][1]
					P20->P20_CUSTO 	:= aXmlCtb[1][n_Ite][2]
					P20->P20_CLUCRO := aXmlCtb[1][n_Ite][3]
					P20->P20_VLRPAG	:= nXmlVlr
					P20->P20_ID		:= FWUUIDV4()
					P20->P20_IDP19	:= cIDP19
					P20->P20_STAREC	:= IIf(!lError,"1","9")	//1=Recebido com sucesso;9=Falha no Recebimento
					P20->P20_STATUS := IIf(!lError,"1","5")	//1=Aguardando Processamento;5=Processamento Cancelado
					P20->P20_TPLIN  := "1"
				P20->(MsUnlock())

			Next

			//Grava Dados Contábeis - Tipo do Documento 'WZ'
			If ValType(oObjTmp) == "O" .And. oObjTmp:RealName == "CRIADOCUMENTOP" .And. ValType(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P) == "A"

				cXmlAux := "3"

				For n_Xml := 2 To Len(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P)

					If ValType(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_AccountGL) == "A"
						aAccCtb	:= oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_AccountGL
					ElseIf ValType(oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_AccountGL:_sAccountGL) == "A"
						aAccCtb	:= oObjTmp:_ContasAPagar:_Documentos:_sDocumentos_P[n_Xml]:_AccountGL:_sAccountGL
					Else
						aAccCtb	:= {}
					EndIf

					//Grava Dados Contábeis - Tipo <> 2
					For n_Ite := 1 to Len(aAccCtb)

						nXmlVlr	:= Val(aAccCtb[n_Ite]:_montanteMoedaPagamento:Text)
						If ValType(nXmlVlr) <> "N"
							nXmlVlr := 0
						EndIf

						RecLock("P20",.T.)
							P20->P20_FILIAL	:= xFilial("P20")
							P20->P20_HIST	:= AllTrim(aAccCtb[n_Ite]:_textoItem:Text)
							P20->P20_ITEMCT	:= AllTrim(aAccCtb[n_Ite]:_numeroItemDocumentoContabilidade:Text)
							P20->P20_NUMATR	:= AllTrim(aAccCtb[n_Ite]:_numeroAtribuicao:Text)
							P20->P20_NUMORD := AllTrim(aAccCtb[n_Ite]:_numeroOrdem:Text)
							P20->P20_SEGMEN := AllTrim(aAccCtb[n_Ite]:_segmento:Text)
							P20->P20_CTBRAZ	:= aXmlCtb[n_Xml][n_Ite][1]
							P20->P20_CUSTO 	:= aXmlCtb[n_Xml][n_Ite][2]
							P20->P20_CLUCRO := aXmlCtb[n_Xml][n_Ite][3]
							P20->P20_VLRPAG	:= nXmlVlr
							P20->P20_ID		:= FWUUIDV4()
							P20->P20_IDP19	:= cIDP19
							P20->P20_STAREC	:= IIf(!lError,"1","9")	//1=Recebido com sucesso;9=Falha no Recebimento
							P20->P20_STATUS := IIf(!lError,"1","5")	//1=Aguardando Processamento;5=Processamento Cancelado
							P20->P20_TPLIN  := cXmlAux
						P20->(MsUnlock())

					Next

					cXmlAux := Soma1(cXmlAux)

					If n_Xml > 34 .Or. Len(cXmlAux) > 1
						Exit
					EndIf

				Next

			EndIf

			//Grava Dados Financeiros - Tipo 2
			For n_Ite := 1 to Len(::ContasAPagar:documentos[1]:AccountPayable)
				
				nXmlVlr	:= ::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:montanteMoedaPagamento
				If ValType(nXmlVlr) <> "N"
					nXmlVlr := 0
				EndIf

				RecLock("P20",.T.)
					P20->P20_FILIAL	:= xFilial("P20")
					P20->P20_HIST	:= AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:textoItem)
					P20->P20_ITEMCT	:= AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:numeroItemDocumentoContabilidade)
					P20->P20_NUMATR	:= AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:numeroAtribuicao)
					P20->P20_IDEXTE	:= AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:idExterno)
					P20->P20_CHAV1	:= AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:chaveReferenciaParceiroNegocios1)
					P20->P20_CHAV2	:= AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:chaveReferenciaParceiroNegocios2)
					P20->P20_CHAV3	:= AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:chaveReferenciaParceiroNegocios3)
					P20->P20_CHVBLQ := AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:chaveBloqueioPagamento)
					P20->P20_CODPG  := AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:formaDePagamento)
					P20->P20_DTBASE	:= STOD(StrTran(AllTrim(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:databasecalculovencimento),"-"))
					P20->P20_DIADES	:= cValtoChar(::ContasAPagar:documentos[1]:AccountPayable[n_Ite]:diasdesconto1)
					P20->P20_VLRPAG	:= nXmlVlr
					P20->P20_ID		:= FWUUIDV4()
					P20->P20_IDP19	:= cIDP19
					P20->P20_STAREC	:= IIf(!lError,"1","9")	//1=Recebido com sucesso;9=Falha no Recebimento
					P20->P20_STATUS := IIf(!lError,"1","5")	//1=Aguardando Processamento;5=Processamento Cancelado
					P20->P20_TPLIN  := "2"
				P20->(MsUnlock())
				
			Next

		End Transaction
		
	END SEQUENCE

	ErrorBlock( bErro )	//Fim do Controle de Erro

	If !Empty(cCtrlErr) //Erro de Execução [Log em console]

        Help(	NIL											,;  
                NIL											,;
                "WS_Dealernet-CriaDocumentoP"               ,;
                NIL											,; 
                cCtrlErr						            ,;
                1											,;	 
                0											,;
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                {"Contate o administrador Protheus"}	     ;
            )    

		FwLogMsg(	"FATAL"									,;		//cSeverity
					NIL										,;		//cTransactionId
					"WS_Dealernet-CriaDocumentoP"	  		,; 		//cGroup
					"WS_Dealernet-CriaDocumentoP"   		,;		//cCategory
					""										,;		//cStep
					""										,;		//cMsgId
					cCtrlErr								,;		//cMessage
					0										,;		//nMensure
					0										,; 		//nElapseTime
					{}		 								 ;		//aMessage
				)    

		cMsgRet	:= StampFSW() + "ERRO FATAL - " + cCtrlErr 
		lError	:= .T.

	EndIf

	If !lError
		cStsRet := "1"	//Sucesso
	ElseIf Empty(cStsRet)
		cStsRet := "9"	//Erro de Sincronizacao
	EndIf

	::oRet:status  	:= cStsRet
	::oRet:mensagem	:= FWNoAccent(cMsgRet)

Return(.T.)

/*/{Protheus.doc} Contabil_Out
			EndPoint - Contabil_Out

@type       EndPoint
@author     Alexandre Caetano
@since      01/09/2025
@version 	12.1.2410
@history	04/05/2026,	Plinio Ribeiro,	Ajustes e Melhorias
@project	CAOA
/*/
WSMETHOD Contabil_Out WSRECEIVE Contabil WSSEND oRet WSSERVICE WSDEALERNET

	Local aXmlCtb		As Array
	Local aDatCtb		As Array

	Local cXmlEmp		As Character
	Local cXmlFil		As Character
	Local cXmlDiv		As Character
	Local cXmlNum		As Character
	Local cXmlLan		As Character
	Local cXmlDat		As Character
	Local cXmlHor		As Character
	Local cXmlLot		As Character
	Local cXmlAux		As Character

	Local cCtrlErr		As Character
	Local cMsgRet		As Character
	Local cStsRet		As Character
	Local cQuery		As Character

	Local nXmlVlr		As Numeric
	Local nTotCtb		As Numeric
	Local nX1 			As Numeric
	Local nX2 			As Numeric

	Local lError		As Logical

	Local bErro			As CodeBlock  

	cMsgRet		:= ""
	cStsRet		:= ""
	cCtrlErr	:= ""
	bErro		:= ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução
	
	BEGIN SEQUENCE

		//Validacao Layout Tag DOCUMENTOS
		If (lError := Len(::Contabil:documentos) < 1)
			cMsgRet	:= StampFSW() + "Falha no recebimento - IDLOTE: " + AllTrim(::Contabil:idLote) + "|DOCUMENTOS: Inválido."
			BREAK
		EndIF

		//DOCUMENTHEADER
		cXmlEmp	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:empresa)
		cXmlFil	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:filial)
		cXmlDiv	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:divisao)
		cXmlNum	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:numeroDocumentoReferencia)
		cXmlLan	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:dataDocumento)
		cXmlDat	:= AllTrim(::Contabil:Data)
		cXmlHor	:= AllTrim(::Contabil:Hora)
		cXmlLot	:= AllTrim(::Contabil:idLote)

		//Validacao Empresa, Filial e Divisao
		If !ValidSM0(cXmlEmp, cXmlFil, cXmlDiv, @cMsgRet)
			cMsgRet	:= StampFSW() + "Falha no recebimento - NUMERODOCUMENTOREFERENCIA: " + cXmlNum + "|" + cMsgRet
			BREAK
		EndIf

		cXmlEmp	:= PadR(cXmlEmp	,GetSX3Cache("P10_EMP"		,"X3_TAMANHO"))
		cXmlFil	:= PadR(cXmlFil	,GetSX3Cache("P10_FIL"		,"X3_TAMANHO"))
		cXmlDiv	:= PadR(cXmlDiv	,GetSX3Cache("P10_DIVIS"	,"X3_TAMANHO"))
		cXmlNum	:= PadR(cXmlNum	,GetSX3Cache("P10_NUMDOC"	,"X3_TAMANHO"))
		cXmlLot	:= PadR(cXmlLot	,GetSX3Cache("P10_IDLOTE"	,"X3_TAMANHO"))
		cXmlDat	:= StrTran(cXmlDat,'-','')		 		
		cXmlLan	:= StrTran(cXmlLan,'-','')		 		

		//Validacao do Motivo da Operacao (1=Incluir;2=Cancelar)
		cXmlAux := AllTrim(::Contabil:documentos[1]:DocumentHeader:motivoOperacao)
		If !("|"+cXmlAux+"|" $ "|1|2|")
			cMsgRet	+= "MOTIVOOPERACAO: " + cXmlAux + " Inválido.|"
		EndIf

		//Verifica se já foi enviado ao Protheus
		P10->(DbSetOrder(1)) //P10_FILIAL+P10_IDLOTE+P10_EMP+P10_FIL+P10_DIVIS
		P10->(DbSeek(xFilial("P10")+cXmlLot+cXmlEmp+cXmlFil+cXmlDiv))
		While P10->(!Eof()) .And. P10->(P10_FILIAL+P10_IDLOTE+P10_EMP+P10_FIL+P10_DIVIS) == xFilial("P10")+cXmlLot+cXmlEmp+cXmlFil+cXmlDiv
			If P10->P10_STAREC == "1" .And. AllTrim(P10->P10_MOTOPR) == cXmlAux
				cMsgRet	+= 	"IDLOTE: "+AllTrim(cXmlLot)+" Duplicidade na integração.|"
				Exit
			EndIf
			P10->(DbSkip())
		End

		//Validacao do Periodo Contabil - CTG_STATUS (1=Aberto;2=Fechado;3=Transportado;4=Bloqueado)
		cQuery	:= "SELECT CTG_STATUS AS STATUS FROM " + RetsqlName("CTG") + " "
		cQuery	+= "WHERE D_E_L_E_T_ = ? AND CTG_FILIAL = ? AND CTG_DTINI <= ? AND CTG_DTFIM >= ?"
		If MpSysExecScalar(ChangeQuery(cQuery),"STATUS",{' ',xFilial("CTG"),cXmlDat,cXmlDat}) <> "1"
			cMsgRet	+= "DATADOCUMENTO: " + DTOC(STOD(cXmlDat)) + " Período Contábil inválido.|"
			cStsRet := "5"	//Período Contábil Fechado
		EndIf

		If Len(::Contabil:documentos[1]:AccountGL) < 1		
			cMsgRet	+= "ACCOUNTGL: Não encontrado.|" 
		EndIf

		aXmlCtb := {}
		nTotCtb	:= 0

		CT1->(DbSetOrder(1)) //CT1_FILIAL+CT1_CONTA
		CTT->(DbSetOrder(1)) //CTT_FILIAL+CTT_CUSTO
		CTH->(DbSetOrder(1)) //CTH_FILIAL+CTH_CLVL
		P52->(DbSetOrder(1)) //P52_FILIAL+P52_CCUSTO+P52_CVALOR

		For nX1 := 1 to Len(::Contabil:documentos)

			aDatCtb := {}

			For nX2 := 1 to Len(::Contabil:documentos[nX1]:AccountGL)

				aAdd(aDatCtb, {"","",""})
										
				//Validacao Valor do título
				nXmlVlr	:= ::Contabil:documentos[nX1]:AccountGL[nX2]:montanteMoedaDocumento
				If ValType(nXmlVlr) <> "N"
					nXmlVlr := 0
				EndIf

				If nXmlVlr <> 0

					//Dados para validação contábil
					If nXmlVlr > 0
						aDatCtb[nX2][1]	:= 	PadR(::Contabil:documentos[nX1]:AccountGL[nX2]:ContaRazaoDebito	,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
					Else
						aDatCtb[nX2][1]	:= 	PadR(::Contabil:documentos[nX1]:AccountGL[nX2]:ContaRazaoCredito,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
					EndIf
					aDatCtb[nX2][2]		:= 	PadR(::Contabil:documentos[nX1]:AccountGL[nX2]:centroCusto		,GetSX3Cache("CTT_CUSTO","X3_TAMANHO"))
					aDatCtb[nX2][3]		:= 	PadR(::Contabil:documentos[nX1]:AccountGL[nX2]:centroLucro		,GetSX3Cache("CTH_CLVL" ,"X3_TAMANHO"))

					//Validacao Conta Contabil
					If CT1->(DbSeek(xFilial("CT1")+aDatCtb[nX2][1]))

						//Validacao Centro de Custo
						If CT1->CT1_CCOBRG == "1" .And. Empty(aDatCtb[nX2][2]) //Centro de Custo
							cMsgRet	+= "CENTROCUSTO["+cValToChar(nX2)+"]: Não informado.|"
						ElseIf !Empty(aDatCtb[nX2][2]) .And. CTT->(!DbSeek(xFilial("CTT")+aDatCtb[nX2][2]))
							cMsgRet	+= "CENTROCUSTO["+cValToChar(nX2)+"]: "+AllTrim(aDatCtb[nX2][2])+" Inválido.|"
						EndIf

						//DePara - Classe de Valor
						If CT1->CT1_CLOBRG == "1" .And. !Empty(aDatCtb[nX2][2]) .And. Empty(aDatCtb[nX2][3]) 
							If P52->(DbSeek(xFilial("P52")+aDatCtb[nX2][2]))
								aDatCtb[nX2][3] := P52->P52_CVALOR
								If P52->P52_MSBLQL <> "2"
									cMsgRet	+= "CENTROLUCRO["+cValToChar(nX2)+"]: "+AllTrim(aDatCtb[nX2][3])+" Bloqueado.|"
								EndIf
							EndIf
						EndIf

						//Validacao Classe de Valor
						If CT1->CT1_CLOBRG == "1" .And. Empty(aDatCtb[nX2][3]) //Classe de Valor
							cMsgRet	+= "CENTROLUCRO["+cValToChar(nX2)+"]: Não informado.|"
						ElseIf !Empty(aDatCtb[nX2][3]) .And. CTH->(!DbSeek(xFilial("CTH")+aDatCtb[nX2][3]))
							cMsgRet	+= "CENTROLUCRO["+cValToChar(nX2)+"]: "+AllTrim(aDatCtb[nX2][3])+" Inválido.|"
						EndIf

						nTotCtb += nXmlVlr
																						
					Else
						cMsgRet	+= "CONTARAZAOCONTABILIDADEGERAL: "+AllTrim(aDatCtb[nX2][1])+" Inválido.|"

					EndIf

				Else
					cMsgRet	+= "MONTANTEMOEDADOCUMENTO["+cValToChar(nX2)+"]: Valor não pode ser 0.|"

				EndIf

			Next

			//Dados para gravação do contábil
			aAdd(aXmlCtb,aDatCtb)
			
		Next

		//Validacao Totais Contábeis
		If nTotCtb <> 0
			cMsgRet	+= "ACCOUNTGL: "+AllTrim(Transform(Abs(nTotCtb),"@E 999,999,999.99"))+" Valores divergentes.|"
		EndIf 

		If Right(cMsgRet,1) == "|"
			cMsgRet := Left(cMsgRet,Len(cMsgRet)-1)
		EndIf

		If !(lError := !Empty(cMsgRet))
			cMsgRet	:= StampFSW() + "Dados Recebidos com sucesso - NUMERODOCUMENTOREFERENCIA: " + AllTrim(cXmlNum)
		Else
			cMsgRet	:= StampFSW() + "Falha no recebimento - NUMERODOCUMENTOREFERENCIA: " + AllTrim(cXmlNum) + "|" + cMsgRet
		EndIf

		BEGIN TRANSACTION

			cIDP10	:= FWUUIDV4()
			
			RecLock("P10",.T.)
				P10->P10_FILIAL := xFilial("P10")
				P10->P10_ID		:= cIDP10
				P10->P10_EMP   	:= cXmlEmp
				P10->P10_DIVIS 	:= cXmlDiv
				P10->P10_FIL	:= cXmlFil
				P10->P10_NUMDOC	:= cXmlNum
				P10->P10_DTLANC	:= StoD(cXmlLan)
				P10->P10_DATA	:= StoD(cXmlDat)
				P10->P10_HORA	:= cXmlHor
				P10->P10_IDLOTE	:= cXmlLot
				P10->P10_TPDOC	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:tipoDocumento)
				P10->P10_MOTOPR	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:motivoOperacao)
				P10->P10_HIST 	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:textoCabecalhoDocumento)
				P10->P10_HIST1	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:chaveCabecalho1)
				P10->P10_HIST2	:= AllTrim(::Contabil:documentos[1]:DocumentHeader:chaveCabecalho2)
				P10->P10_MSGREC	:= StrTran(cMsgRet,"|",CRLF)
				P10->P10_DATREC	:= Date()
				P10->P10_HORREC	:= Time()
				P10->P10_STAREC	:= IIf(!lError,"1","9")	//1=Recebido com sucesso;9=Falha no Recebimento
				P10->P10_STATUS := IIf(!lError,"1","9")	//1=Aguardando Processamento;9=Processamento Cancelado
			P10->(MsUnlock())

			For nX1 := 1 to Len(::Contabil:documentos)

				For nX2 := 1 to Len(::Contabil:documentos[nX1]:AccountGL)

					nXmlVlr	:= ::Contabil:documentos[nX1]:AccountGL[nX2]:montanteMoedaDocumento
					If ValType(nXmlVlr) <> "N"
						nXmlVlr := 0
					EndIf

					//Dados OK - Grava Item 
					RecLock("P11",.T.)
						P11->P11_FILIAL := xFilial("P11")
						P11->P11_ID		:= FWUUIDV4()
						P11->P11_IDP10	:= cIDP10
						P11->P11_VLRPAG	:= nXmlVlr	//::Contabil:documentos[nX1]:AccountGL[nX2]:montanteMoedaDocumento
						P11->P11_HIST	:= ::Contabil:documentos[nX1]:AccountGL[nX2]:textoItem
						P11->P11_NUMATR	:= ::Contabil:documentos[nX1]:AccountGL[nX2]:numeroAtribuicao
						P11->P11_NUMORD := ::Contabil:documentos[nX1]:AccountGL[nX2]:numeroOrdem
						P11->P11_SEGUEM := ::Contabil:documentos[nX1]:AccountGL[nX2]:segmento
						P11->P11_ITECTB := ::Contabil:documentos[nX1]:AccountGL[nX2]:numeroItemDocumentoContabilidade //semelhante a parcela	
						/* ATENCAO: VERIFICAR NECESSIDADE DOS CAMPOS ABAIXO
						If nXmlVlr > 0
							P11->P11_CONTAD := aXmlCtb[nX1][nX2][1]	//::Contabil:documentos[nX1]:AccountGL[nX2]:ContaRazaoDebito
						Else
							P11->P11_CONTAC := aXmlCtb[nX1][nX2][1]	//::Contabil:documentos[nX1]:AccountGL[nX2]:ContaRazaoCredito
						EndIf */
						P11->P11_CTBRAZ	:= aXmlCtb[nX1][nX2][1]	//::Contabil:documentos[nX1]:AccountGL[nX2]:contaRazaoContabilidadeGeral
						P11->P11_CUSTO 	:= aXmlCtb[nX1][nX2][2]	//::Contabil:documentos[nX1]:AccountGL[nX2]:centroCusto
						P11->P11_CUSTOL	:= aXmlCtb[nX1][nX2][3]	//::Contabil:documentos[nX1]:AccountGL[nX2]:centroLucro
						P11->P11_STAREC	:= IIf(!lError,"1","9")	//1=Recebido com sucesso;9=Falha no Recebimento
						P11->P11_STATUS := IIf(!lError,"1","5")	//1=Aguardando Processamento;5=Processamento Cancelado
						P11->P11_TPLIN  := "1"											
					P11->(MsUnlock())

				Next			
					
			Next

		END TRANSACTION

	END SEQUENCE

	ErrorBlock( bErro )

	If !Empty(cCtrlErr) //Erro de Execução 

        Help(	NIL											,;  
                NIL											,;
                "WS_Dealernet-Contabil_Out"                 ,;
                NIL											,; 
                cCtrlErr						            ,;
                1											,;	 
                0											,;
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                NIL											,; 
                {"Contate o administrador Protheus"}	     ;
            )    

		//Log em console
		FwLogMsg(	"FATAL"									,;		//cSeverity
					NIL										,;		//cTransactionId
					"WS_Dealernet-Contabil_Out"	    		,; 		//cGroup
					"WS_Dealernet-Contabil_Out"    			,;		//cCategory
					""										,;		//cStep
					""										,;		//cMsgId
					cCtrlErr								,;		//cMessage
					0										,;		//nMensure
					0										,; 		//nElapseTime
					{}		 								 ;		//aMessage
				)    

		cMsgRet	:= StampFSW() + "ERRO FATAL - " + cCtrlErr 
		lError 	:= .T.

	EndIf

	If !lError
		cStsRet := "1"	//Sucesso
	ElseIf Empty(cStsRet)
		cStsRet := "9"	//Erro de Sincronizacao
	EndIf

	::oRet:status  	:= cStsRet
	::oRet:mensagem	:= FWNoAccent(cMsgRet)

Return(.T.)	

/*/{Protheus.doc} LancamentoRecebimentoCaixa_Out
			EndPoint - LancamentoRecebimentoCaixa_Out

@type       EndPoint
@author     Alexandre Caetano
@since      01/09/2025
@version 	12.1.2410
@project	CAOA
/*/
WSMETHOD LancamentoRecebimentoCaixa_Out WSRECEIVE recebimentoCaixa WSSEND oRetRecebCx WSSERVICE WSDEALERNET
	Local aDadosP46			as array	
	Local aDadosCtb			as array
	Local aFilLog			as array	
	Local cXmlEmp			as character
	Local cXmlFil			as character
	Local cXmlDiv			as character
	Local cStRet			as character
	Local cMsRet			as character
	Local cXmlCNPJ			as character
	Local cXmlCPF			as character			
	Local cXmlCntGeral		as character			
	Local cXmlCLucro		as character						
	Local cCtrlErr			as character
	Local cMsOK				as character
	Local cQry				as character
	Local cAliasP46			as character
	Local cMsRetTot			as character
	Local bErro	 			as codeblock
	Local lExistP46			as logical	
	Local lRegVld			as logical
	Local n_Ite				as numeric
	Local dDtVenc           as date
	Local oQryP46			as object

	DbSelectArea("P46")

	cCtrlErr			:= ""
	bErro	        	:= ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução
	
	Begin Sequence

		cStRet			:= "1"
		cMsRet			:= ""
		aDadosCtb		:= {}
		aDadosP46		:= {}
		aFilLog			:= {}
		cMsOK			:= StampFSW() + "Dados Contas a Receber Recebidos com Sucesso"	
		lExistP46		:= .f.
		cMsRetTot		:= ""
		lRegVld			:= .t.

		if Len( ::recebimentoCaixa:documentos )	 < 1
			lRegVld	:= .f.
			cMsRetTot	+= 	"TAG |DOCUMENTOS| não é um array - impossível gravar dadados"
		Endif	

		For n_Ite	:= 1 to Len( ::recebimentoCaixa:documentos )

			cXmlEmp := PadR( ::recebimentoCaixa:documentos[n_Ite]:empresa	,GetSX3Cache("P46_EMP"		,"X3_TAMANHO"	) 	)
			cXmlFil	:= PadR( ::recebimentoCaixa:documentos[n_Ite]:filial	,GetSX3Cache("P46_FIL"		,"X3_TAMANHO"	) 	)
			cXmlDiv	:= PadR( ::recebimentoCaixa:documentos[n_Ite]:divisao	,GetSX3Cache("P46_DIVIS"	,"X3_TAMANHO"	) 	)	

			If !(lRegVld := ValidSM0(cXmlEmp, cXmlFil, cXmlDiv, @cMsRetTot))
				Exit
			EndIf

			aAdd(aFilLog, cFilAnt)
		
		Next

		If !lRegVld
			cStRet	:= "9"
			Break
		EndIf	

		For n_Ite	:= 1 to Len( ::recebimentoCaixa:documentos )

			cFilAnt := aFilLog[n_Ite]
			cNumEmp := cEmpAnt + cFilAnt

			cXmlEmp := PadR( ::recebimentoCaixa:documentos[n_Ite]:empresa	,GetSX3Cache("P46_EMP"		,"X3_TAMANHO"	) 	)
			cXmlFil	:= PadR( ::recebimentoCaixa:documentos[n_Ite]:filial	,GetSX3Cache("P46_FIL"		,"X3_TAMANHO"	) 	)
			cXmlDiv	:= PadR( ::recebimentoCaixa:documentos[n_Ite]:divisao	,GetSX3Cache("P46_DIVIS"	,"X3_TAMANHO"	) 	)	

			//Valida se dado enviado ja existe na base com status de a processar ou processado
			cQry	:= " SELECT P46.R_E_C_N_O_ AS RECP46 					"  
			cQry	+= " FROM " + RetSQLName("P46") + " P46 				"
			cQry	+= " WHERE P46_FILIAL 	= ? 							"
			cQry	+= " AND P46_EMP  		= ?								"
			cQry	+= " AND P46_DIVIS 		= ?								"
			cQry	+= " AND P46_FIL  		= ?								"
			cQry	+= " AND P46_DTCAIX  	= ?								"
			cQry	+= " AND P46_TPDCCX 	= ?								"
			cQry	+= " AND P46_MODALI 	= ?								"
			cQry	+= " AND P46_NUMDOC 	= ?								"
			cQry	+= " AND P46_PARCEL		= ?								"
			cQry	+= " AND (		P46_STATUS 	= '1'						"
			cQry	+= "		OR	P46_STATUS 	= 'F' )						"
			cQry	+= " AND P46.D_E_L_E_T_ = ' '							"			

			oQryP46	:= FWPreparedStatement():New( cQry )
			oQryP46:SetString( 01	,FWxFilial("P46")	)
			oQryP46:SetString( 02	,cXmlEmp	)
			oQryP46:SetString( 03	,cXmlDiv	)
			oQryP46:SetString( 04	,cXmlFil	)
			oQryP46:SetString( 05	,StrTran( ::recebimentoCaixa:documentos[n_Ite]:DataCaixa				,'-'		,'' ) 	)
			oQryP46:SetString( 06	,"LC")
			oQryP46:SetString( 07	,PadR( ::recebimentoCaixa:documentos[n_Ite]:modalidade					,GetSX3Cache("P46_MODALI"	,"X3_TAMANHO"	) 	)	)
			oQryP46:SetString( 08	,PadR( ::recebimentoCaixa:documentos[n_Ite]:numeroDocumentoReferencia	,GetSX3Cache("P46_NUMDOC"	,"X3_TAMANHO"	) 	)	)
			oQryP46:SetString( 09	,PadR( ::recebimentoCaixa:documentos[n_Ite]:numeroParcelaCorrespondente	,GetSX3Cache("P46_PARCEL"	,"X3_TAMANHO"	) 	)	)

			cAliasP46	:= MPSYSOpenQuery( oQryP46:GetFixQuery() )

			If (cAliasP46)->( !EoF() )
				lExistP46	:= .T.
				P46->( dbGoTo( (cAliasP46)->RECP46  ) )
			EndIf

			If lExistP46

				lRegVld		:= .F.
				cStRet		:= "1"
				cMsRetTot	+= 	"Informação já existe na base Protheus - LINHA [" + cValtoChar(n_Ite) + "]"													+ CRLF	+;
								"Filial logada  " 	+ cFilAnt 			+ " |Empresa " 		+ P46->P46_EMP 				+ " |Divisão " 	+ P46->P46_DIVIS 	+ CRLF 	+;
								"Filial envio " 	+ P46->P46_FIL 		+ " |Data Cx " 		+ DtoC( P46->P46_DTCAIX)	+ " |Tipo "		+ P46->P46_TPDCCX 	+ CRLF	+; 
								"Modalidade " 		+ P46->P46_MODALI 	+ " |Documento "	+ P46->P46_NUMDOC												+ CRLF 	+;
								"Status Protheus "	+ P46->P46_STATUS 	+ iif( P46->P46_STATUS == "1" ,"-Não Processado"	,"-Fechado" )					+ CRLF 	

			Else

				cStRet	:= "1"
				cMsRet	:= ""		
			
				//Dados para validação de duplicidade
				cXmlCNPJ		:= PadR( ::recebimentoCaixa:documentos[n_Ite]:cnpj							,GetSX3Cache("A1_CGC"		,"X3_TAMANHO") )
				cXmlCPF			:= PadR( ::recebimentoCaixa:documentos[n_Ite]:cpf	 						,GetSX3Cache("A1_CGC"		,"X3_TAMANHO") )

				aDadosP46		:= {}
				aAdd( aDadosP46	,cXmlCNPJ	)
				aAdd( aDadosP46	,cXmlCPF	)
				//---

				//Dados contábeis 
				cXmlCntGeral	:= PadR( ::recebimentoCaixa:documentos[n_Ite]:ContaRazaoContabilidadeGeral	,GetSX3Cache("CT1_CONTA"	,"X3_TAMANHO") )
				cXmlCLucro		:= PadR( ::recebimentoCaixa:documentos[n_Ite]:centroLucro					,GetSX3Cache("CTH_CLVL"		,"X3_TAMANHO") )					
				
				aDadosCtb		:= {}
				aAdd( aDadosCtb	,{ cXmlCntGeral	,"CT1" }	)
				aAdd( aDadosCtb	,{ cXmlCLucro	,"CTH" }	)
				//---

				//Valores
				nXmlVlrDoc	:= ::recebimentoCaixa:documentos[n_Ite]:valorTotalDocumento
				nXmlVlrPar	:= ::recebimentoCaixa:documentos[n_Ite]:valorParcelaCorrespondente
				nXmlVlrTax	:= ::recebimentoCaixa:documentos[n_Ite]:valorTaxaADM
				nXmlVlrPer	:= ::recebimentoCaixa:documentos[n_Ite]:percentualTaxaADM

				//Vencimentos
				If !Empty( StoD( StrTran( ::recebimentoCaixa:documentos[n_Ite]:dataVencimentoParcela	,'-'	,'' )))					
					dDtVenc := StoD( StrTran( ::recebimentoCaixa:documentos[n_Ite]:dataVencimentoParcela	,'-'	,'' ))
				Else
					dDtVenc := StoD( StrTran( ::recebimentoCaixa:documentos[n_Ite]:DataCaixa			,'-'		,'' ))
				Endif

				if Valtype( nXmlVlrDoc ) <> "N"
					nXmlVlrDoc	:= 0
					
					lRegVld	:= .f.
					cStRet	:= "9"
					cMsRet	+= 	"Valor Total Documento não pode ser zero " + CRLF
				Endif

				if Valtype( nXmlVlrPar ) <> "N"

					nXmlVlrPar	:= 0		

					lRegVld	:= .f.
					cStRet	:= "9"
					cMsRet	+= 	"Valor Parcela Correspondente não pode ser zero " + CRLF

				Endif
				
				if Valtype( nXmlVlrTax ) <> "N"
					nXmlVlrTax	:= 0	
				Endif
				
				if Valtype( nXmlVlrPer ) <> "N"
					nXmlVlrPer	:= 0
				Endif
				//---

				if	!VldZZR( aDadosP46	,@cMsRet 			) 	.or. ;
					!VldCtb( aDadosCtb	,@cMsRet	,n_Ite 	) 	

					lRegVld	:= .f.	
					cStRet	:= "9"

				Endif			
									
				RecLock("P46",.T.)
					P46->P46_FILIAL			:= FWxFilial("P46")
					P46->P46_EMP            := cXmlEmp
					P46->P46_DIVIS          := cXmlDiv
					P46->P46_FIL            := cXmlFil
					P46->P46_DATA           := StoD( StrTran( ::recebimentoCaixa:documentos[n_Ite]:DataCaixa			,'-'		,'' ) 		)
					P46->P46_CGC            := iif( Empty( cXmlCPF )													,cXmlCNPJ	,cXmlCPF	)
					P46->P46_DTCAIX         := StoD( StrTran( ::recebimentoCaixa:documentos[n_Ite]:dataCaixa			,'-'		,'' ) 		)
					P46->P46_NUMDOC         := ::recebimentoCaixa:documentos[n_Ite]:numeroDocumentoReferencia
					P46->P46_NUMATR         := ::recebimentoCaixa:documentos[n_Ite]:numeroAtribuicao
					P46->P46_MOTIVO         := ::recebimentoCaixa:documentos[n_Ite]:motivo
					P46->P46_MODALI         := ::recebimentoCaixa:documentos[n_Ite]:modalidade
					P46->P46_PARCEL         := ::recebimentoCaixa:documentos[n_Ite]:numeroParcelaCorrespondente
					P46->P46_VLRDOC         := ::recebimentoCaixa:documentos[n_Ite]:valorTotalDocumento
					P46->P46_VALPAR         := ::recebimentoCaixa:documentos[n_Ite]:valorParcelaCorrespondente
					P46->P46_HIST           := ::recebimentoCaixa:documentos[n_Ite]:textoItem
					P46->P46_CUSTO          := ::recebimentoCaixa:documentos[n_Ite]:centroLucro
					P46->P46_CODRAZ         := ::recebimentoCaixa:documentos[n_Ite]:contaRazaoContabilidadeGeral
					P46->P46_DOCPAR         := ::recebimentoCaixa:documentos[n_Ite]:codigoDocumentoParceiro
					P46->P46_NSU            := ::recebimentoCaixa:documentos[n_Ite]:numeroNSU
					P46->P46_DATNSU         := StoD( StrTran( ::recebimentoCaixa:documentos[n_Ite]:dataNSU					,'-'	,'' )		)
					P46->P46_DTVENC         := dDtVenc
					P46->P46_TXADM          := ::recebimentoCaixa:documentos[n_Ite]:valorTaxaADM
					P46->P46_PERCTX         := ::recebimentoCaixa:documentos[n_Ite]:percentualTaxaADM
					P46->P46_IDLOTE         := ::idLote
					P46->P46_TPDCCX   		:= "LC"
					
					//ACSJ - Campos Controle de Recebimento
					P46->P46_ID	  			:= FWUUIDV4()
					P46->P46_STAREC        	:= cStRet
					P46->P46_STATUS			:= cStRet
					P46->P46_DATREC			:= date()
					P46->P46_HORREC			:= time()
					P46->P46_MSGREC			:= iif( lRegVld	,cMsOK	,cMsRet)
					//---		

				P46->( MsUnlock() )

				cMsRetTot	+= cMsRet
			Endif

			(cAliasP46)->( dbCloseArea() )
    		FreeObj(oQryP46) 	

		Next
				
	End Sequence

	ErrorBlock( bErro )

	If !Empty(cCtrlErr) //Erro de Execução 

        Help(	NIL													,;  
                NIL													,;
                "WS_Dealernet-LancamentoRecebimentoCaixa_Out"		,;
                NIL													,; 
                cCtrlErr						            		,;
                1													,;	 
                0													,;
                NIL													,; 
                NIL													,; 
                NIL													,; 
                NIL													,; 
                NIL													,; 
                {"Contate o administrador Protheus"}	    		 ;
            )    

		//Log em console
		FwLogMsg(	"FATAL"											,;		//cSeverity
					NIL												,;		//cTransactionId
					"WS_Dealernet-LancamentoRecebimentoCaixa_Out"	,; 		//cGroup
					"WS_Dealernet-LancamentoRecebimentoCaixa_Out"	,;		//cCategory
					""												,;		//cStep
					""												,;		//cMsgId
					cCtrlErr										,;		//cMessage
					0												,;		//nMensure
					0												,; 		//nElapseTime
					{}		 										 ;		//aMessage
				)    

		cStRet		:= "9"
		cMsRetTot	:= "Erro - " + cCtrlErr
		
	Endif	

	if Empty( cMsRetTot ) 
		cMsRetTot	:=  "Dados do Lançamento de Caixa recebido com sucesso"
	Endif

	::oRetRecebCx:status 	:= cStRet
	::oRetRecebCx:mensagem 	:= StampFSW() +  cMsRetTot
	
Return(.T.)
/*/{Protheus.doc} FechamentoCaixa_Out
			EndPoint - FechamentoCaixa_Out

@type       EndPoint
@author     Alexandre Caetano
@since      22/09/2025
@version 	12.1.2410
@project	CAOA
@History	Alexandre Caetano		22/03/2026	- 	Alterada validação de duplicidade 
														[Permite "n" envios da mesma modalidade na mesma data	]
														[Não recebe dados se o Fechamento ja foi realizado		]
/*/
WSMETHOD FechamentoCaixa_Out WSRECEIVE sistema, data, hora, idLote, fechamentoCaixa WSSEND oRetFechaCx WSSERVICE WSDEALERNET
	Local aDadosCtb		as array
	Local cXmlEmp		as character
	Local cXmlFil		as character
	Local cXmlDiv		as character
	Local cCtrlErr		as character
	Local cStRet		as character
	Local cStatus		as character
	Local cMsRet		as character
	Local cMsOK			as character
	Local cXmlCntLj		as character
	Local cXmlCntdb		as character
	Local cQry			as character
	Local bErro			as codeblock
	Local lRegVld		as logical
	Local lExistP46		as logical
	Local nXmlVlrCr		as numeric
	Local nXmlVlrDb		as numeric
	Local oQryP46		as object
	
	cCtrlErr			:= ""
	bErro	    		:= ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução
	
	Begin Sequence

		cStRet			:= "1"
		cStatus			:= "1"
		cMsRet			:= StampFSW()
		aDadosCtb		:= {}
		cMsOK			:= StampFSW() + "Dados do Fechamento de Caixa recebido com sucesso "
		lRegVld			:= .t.
		cQry			:= ""
		lExistP46		:= .f.

		cXmlEmp			:= PadR( ::fechamentoCaixa:empresa	,GetSX3Cache("P46_EMP"		,"X3_TAMANHO"	) 	)
		cXmlFil			:= PadR( ::fechamentoCaixa:filial	,GetSX3Cache("P46_FIL"		,"X3_TAMANHO"	) 	)
		cXmlDiv			:= PadR( ::fechamentoCaixa:divisao	,GetSX3Cache("P46_DIVIS"	,"X3_TAMANHO"	) 	)

		If !(lRegVld := ValidSM0(cXmlEmp, cXmlFil, cXmlDiv, @cMsRet))
			cStRet	:= "9"		
			Break
		EndIf

		DbSelectArea("P46")		

		//Valida se dado enviado ja existe na base com status de a processar ou processado
		cQry	:= " SELECT P46.R_E_C_N_O_ AS RECP46 					"  
		cQry	+= " FROM " + RetSQLName("P46") + " P46 				"
		cQry	+= " WHERE P46_FILIAL 	= ? 							"	
		cQry	+= " AND P46_EMP  		= ?								"
		cQry	+= " AND P46_DIVIS 		= ?								"
		cQry	+= " AND P46_FIL  		= ?								"
		cQry	+= " AND P46_DTCAIX  	= ?								"
		cQry	+= " AND P46_TPDCCX 	= ?								"
		cQry	+= " AND P46_MODALI 	= ?								"		
		cQry	+= " AND P46_STATUS 	= 'F' 							"
		cQry	+= " AND P46.D_E_L_E_T_ = ' '							"

		oQryP46	:= FWPreparedStatement():New( cQry )
		oQryP46:SetString( 01	,FWxFilial("P46")	)
		oQryP46:SetString( 02	,cXmlEmp	)
		oQryP46:SetString( 03	,cXmlDiv	)
		oQryP46:SetString( 04	,cXmlFil	)
		oQryP46:SetString( 05	,StrTran( ::fechamentoCaixa:DataCaixa				,'-'		,'' ) 	)
		oQryP46:SetString( 06	,"CX")
		oQryP46:SetString( 07	,PadR( ::fechamentoCaixa:modalidade					,GetSX3Cache("P46_MODALI"	,"X3_TAMANHO"	) 	)	)

		cAliasP46	:= MPSYSOpenQuery( oQryP46:GetFixQuery() )

		If (cAliasP46)->( !EoF() )
			lExistP46	:= .T.
			P46->( dbGoTo( (cAliasP46)->RECP46 ) )
		EndIf

		(cAliasP46)->( dbCloseArea() )
    	FreeObj(oQryP46)
		
		If lExistP46

			lRegVld		:= .F.
			cStRet		:= "9"
			cStatus		:= "E"
			cMsRet		+= 	"O Fechamento de Caixa ja foi realizado para esta data - "	+ DtoC( P46->P46_DTCAIX )										+ CRLF	+;							
							"Filial logada  " 	+ cFilAnt 			+ " |Empresa " 		+ P46->P46_EMP 				+ " |Divisão " 	+ P46->P46_DIVIS 	+ CRLF 	+;
							"Filial envio " 	+ P46->P46_FIL 		+ " |Data Cx " 		+ DtoC( P46->P46_DTCAIX)	+ " |Tipo "		+ P46->P46_TPDCCX 	+ CRLF	+; 
							"Modalidade " 		+ P46->P46_MODALI 	+ " |Documento "	+ P46->P46_NUMDOC 												+ CRLF 	+;
							"Status Protheus  "	+ "DATA CAIXA FECHADA"																					+ CRLF	

		Else

			cXmlCntLj	:= PadR( ::fechamentoCaixa:contaContabilLoja		,GetSX3Cache("CT1_CONTA"		,"X3_TAMANHO") )
			cXmlCntdb	:= PadR( ::fechamentocaixa:contatransitoriadebito	,GetSX3Cache("CT1_CONTA"		,"X3_TAMANHO") )

			aAdd( aDadosCtb	,{ cXmlCntLj	,"CT1" } ) 
			aAdd( aDadosCtb	,{ cXmlCntdb	,"CT1" } )

			//Valores
			nXmlVlrCr		:= ::fechamentoCaixa:valorlancamentocreditonegativo
			nXmlVlrDb		:= ::fechamentoCaixa:valorlancamentodebito

			if Valtype( nXmlVlrCr ) <> "N"
				
				nXmlVlrCr	:= 0	

				lRegVld	:= .f.
				cStRet	:= "1"
				cStatus	:= "E"
				cMsRet	+= 	"Valor Lançamento Crédito Negativo não pode ser zero " + CRLF	

			Endif
			
			if Valtype( nXmlVlrDb ) <> "N"
				
				nXmlVlrDb	:= 0

				lRegVld	:= .f.
				cStRet	:= "1"
				cStatus	:= "E"
				cMsRet	+= 	"Valor Lançamento Débito não pode ser zero " + CRLF

			Endif

			if !VldCtb( aDadosCtb	,@cMsRet	,1 ) 	
				lRegVld	:= .f.	
				cStRet	:= "1"
				cStatus	:= "E"
			Endif
			
			RecLock( "P46"	,.T. )
				P46->P46_FILIAL			:= FWxFilial("P46")
				P46->P46_EMP            := cXmlEmp
				P46->P46_DIVIS          := cXmlDiv
				P46->P46_FIL            := cXmlFil
				
				P46->P46_DOCPAR         := ::fechamentoCaixa:codigoDocumentoParceiro
				P46->P46_DATA           := StoD(StrTran(::fechamentoCaixa:dataLancamentoSAP,'-',''))
				P46->P46_HIST           := ::fechamentoCaixa:textoCabecalho
				P46->P46_DTCAIX         := StoD(StrTran(::fechamentoCaixa:dataCaixa,'-',''))
				P46->P46_CODRAZ         := cXmlCntLj
				P46->P46_TXTCXC         := ::fechamentoCaixa:historicoContabilFechamento
				P46->P46_VALPAR         := nXmlVlrCr
				P46->P46_CCTRAN         := cXmlCntdb
				P46->P46_VLRDOC         := nXmlVlrDb
				P46->P46_MODALI         := ::fechamentoCaixa:modalidade
				P46->P46_TPDCCX         := "CX"
				P46->P46_IDLOTE         := ::idLote

				//ACSJ - Campos Controle de Recebimento
				P46->P46_ID	  			:= FWUUIDV4()
				P46->P46_STAREC        	:= cStRet
				P46->P46_STATUS			:= cStRet
				P46->P46_DATREC			:= date()
				P46->P46_HORREC			:= time()
				P46->P46_MSGREC			:= iif( lRegVld	,cMsOK	,cMsRet)
				//---		
			P46->( MsUnlock() )

		Endif

	End Sequence

	ErrorBlock( bErro )

	If !Empty(cCtrlErr) //Erro de Execução 

        Help(	NIL													,;  
                NIL													,;
                "WS_Dealernet-FechamentoCaixa_Out"					,;
                NIL													,; 
                cCtrlErr						            		,;
                1													,;	 
                0													,;
                NIL													,; 
                NIL													,; 
                NIL													,; 
                NIL													,; 
                NIL													,; 
                {"Contate o administrador Protheus"}	    		 ;
            )    

		//Log em console
		FwLogMsg(	"FATAL"											,;		//cSeverity
					NIL												,;		//cTransactionId
					"WS_Dealernet-FechamentoCaixa_Out"				,; 		//cGroup
					"WS_Dealernet-FechamentoCaixa_Out"				,;		//cCategory
					""												,;		//cStep
					""												,;		//cMsgId
					cCtrlErr										,;		//cMessage
					0												,;		//nMensure
					0												,; 		//nElapseTime
					{}		 										 ;		//aMessage
				)    

		cStRet	:= "9"
		cMsRet	:= "Erro - " + cCtrlErr
		lRegVld	:= .f.
		
	Endif	
	
	::oRetFechaCx:status 	:= cStRet
	::oRetFechaCx:mensagem 	:= iif( lRegVld	,cMsOK	,cMsRet)

Return( .T. )

//Funções auxiliares de validação 
//*******************************
/*/{Protheus.doc} VldZZV
			Verifica se o cliente existe na tabela SA1
			Pequisa executada via CGC enviado no XML

@type       Static function
@author     Alexandre Caetano
@since      25/08/2025
@param      aDadosZZV	,array		,[1]-CNPJ
									 [2]-CPF
			cMsgVld		,character	,Mensagem de Retorno [Referência]

@return		lRet		,logical	,.t.=OK
									 .f.=False
@version 	12.1.2410
@project	CAOA
/*/
Static Function VldZZV(	aDadosZZV	as array		,;
						cMsRet		as character	,;						
						cCgc		as character	 ;
						)
	Local lRet		as logical

	Default cMsRet	:= ""
	
	lRet			:= .t.
	cCgc			:= ""

	//1-Verifica se o CNPJ ou CPF enviado é válido
	if !Empty( aDadosZZV[1] ) .and. Empty( aDadosZZV[2] ) 		//CNPJ

		if Cgc( aDadosZZV[1] )
			cCgc	:= aDadosZZV[1]
		else
			lRet		:= .f.
			cMsRet		+= "CNPJ inválido " + CRLF
		Endif
				
	Elseif !Empty( aDadosZZV[2] ) .and. Empty( aDadosZZV[1] ) 	//CPF
		
		if Cgc( aDadosZZV[2] )
			cCgc	:= aDadosZZV[2]
		else
			lRet		:= .f.
			cMsRet		+= "CPF inválido " + CRLF
			cCgc		:= ""
		Endif

	Else
		lRet		:= .f.

		if Empty( aDadosZZV[2] ) .and. Empty( aDadosZZV[1] )
			cMsRet		+= "CNPJ/CPF não enviados - Campo obrigatório " + CRLF
		Elseif !Empty( aDadosZZV[2] ) .and. !Empty( aDadosZZV[1] )
			cMsRet		+= "Enviado CNPJ e CPF dados icorretos " 		+ CRLF		
		Endif

	Endif

Return(lRet)
/*/{Protheus.doc} VldZZX
			Verifica se o cliente existe na tabela SA2
			Pequisa executada via CGC enviado no XML

@type       Static function
@author     Alexandre Caetano
@since      25/08/2025
@param      aDadosZZX	,array		,[1]-CNPJ								
			cMsgVld		,character	,Mensagem de Retorno [Referência]

@return		lRet		,logical	,.t.=OK
									 .f.=False
@version 	12.1.2410
@project	CAOA
/*/
Static Function VldZZX(	aDadosZZX	as array		,;
						cMsRet		as character	,;						
						cCgc		as character	 ;
						)					
	Local lRet		as logical

	lRet			:= .t.
	cCGC			:= ""

	if Cgc( aDadosZZX[1] )
		cCGC	:= aDadosZZX[1]
	else
		lRet		:= .f.
		cMsRet		+= "CNPJ inválido"
	Endif

Return(lRet)
/*/{Protheus.doc} VldZZR
			Verifica se o CNPJ/CPF enviado é válido

@type       Static function
@author     Alexandre Caetano
@since      25/08/2025
@param      aDadosP46	,array		,[1]-CNPJ
									 [2]-CPF
			cMsgVld		,character	,Mensagem de Retorno [Referência]

@return		lRet		,logical	,.t.=OK
									 .f.=False
@version 	12.1.2410
@project	CAOA
/*/
Static Function VldZZR(	aDadosP46	as array		,;
						cMsRet		as character	 ;						
						)
	Local lRet		as logical
	Local cAliasSA1	as character
	Local cCGC		as character

	lRet			:= .t.
	cAliasSA1		:= GetNextAlias()	
	cCGC			:= ""

	//1-Verifica se o CNPJ ou CPF enviado é válido
	if !Empty( aDadosP46[1] ) .and. Empty( aDadosP46[2] ) 		//CNPJ

		if Cgc( aDadosP46[1] )
			cCGC	:= aDadosP46[1]
		else
			lRet		:= .f.
			cMsRet		+= "CNPJ inválido " + CRLF
		Endif
				
	Elseif !Empty( aDadosP46[2] ) .and. Empty( aDadosP46[1] ) 	//CPF
		
		if Cgc( aDadosP46[2] )
			cCGC	:= aDadosP46[2]
		else
			lRet		:= .f.
			cMsRet		+= "CPF inválido " + CRLF
		Endif

	Else

		lRet		:= .f.

		if Empty( aDadosP46[2] ) .and. Empty( aDadosP46[1] )
			cMsRet		+= "CNPJ/CPF não enviados - Campo obrigatório " + CRLF
		Elseif !Empty( aDadosP46[2] ) .and. !Empty( aDadosP46[1] )
			cMsRet		+= "Enviado CNPJ e CPF dados icorretos " 		+ CRLF
		Endif

	Endif

Return(lRet)
/*/{Protheus.doc} VldXmlP10
			Valida dados do XML 
			Integração Contábil_Out 

@type       Static function
@author     Alexandre Caetano
@since      21/08/2025
@param      aDadosXml	,array		,[1]-Tipo Doc
									 [2]-Data Lançamento									

			cMsRet		,character	,Mensagem de Retorno [Referência]

@return		lRet		,logical	,.t.=OK
									 .f.=False
@version 	12.1.2410
@project	CAOA
/*/
Static Function VldXmlP10(	aDadosXml	as array		,;
							cMsRet		as character	,;
							n_Ite		as numeric	 	 ;
						 )
	Local lRet		as logical
	Local cFS_TpDoc	as character

	lRet			:= .f.
	cFS_TpDoc		:= SuperGetMV( "FS_DLRNETC"	,.F.	,"ME|MS|CF" )

	//[1]-Tipo Doc
	if !( aDadosXml[1] $ cFS_TpDoc ) 		
		cMsRet		:= "Tipo de documento inválido " 
	Endif

	//[2]-Data Lançamento
	if Empty( aDadosXml[2] )
		cMsRet		:= "Data de Lançamento inválido " 
	Endif
	//---

	if Empty(cMsRet)
		lRet	:= .t.		
	Else
		cMsRet	+= cMsRet + " [Linha Cabec" + Strzero(n_Ite	,3	,0)	+ "]" + CRLF
	Endif


Return( lRet )

/*/{Protheus.doc} AddHstCR
Acrescenta um texto ao historico consolidado, sem repetir o chassi.

@type function
@author Pedro Oliveira
@since 09/11/2026
@version 1.0.0
@param aHstCons, array, Historicos ja acumulados
@param cTexto, character, Texto do item
@param cChassi, character, Chassi do cabecalho
@return nil
/*/
Static Function AddHstCR(aHstCons, cTexto, cChassi)
	Local cItem := ""

	If ValType(cTexto) <> "C"
		Return Nil
	EndIf

	cItem := AllTrim(cTexto)
	If Empty(cItem) .Or. cItem == AllTrim(cChassi)
		Return Nil
	EndIf

	If AScan(aHstCons, {|x| AllTrim(x) == cItem}) == 0
		aAdd(aHstCons, cItem)
	EndIf

Return Nil

/*/{Protheus.doc} VldSA1
			Verifica se o cliente existe na tabela SA1
			Pequisa executada via CGC enviado no XML

@type       Static function
@author     Alexandre Caetano
@since      25/08/2025
@param      cXmlCGCCl	,character	,CGC enviado no XML
			MsgVld		,character	,Mensagem de Retorno [Referência]

@return		lRet		,logical	,.t.=OK
									 .f.=False
@version 	12.1.2410
@project	CAOA
/*/
Static Function VldSA1(	cXmlCGCCl	as character	,;
						cMsgVld		as character	,;
						cA1Nome		as character	 ;
					  ) 
	Local cAliasSA1		as character
	Local lRet			as logical

	Default	cMsgVld		:= ""

	cAliasSA1		 	:= GetNextAlias()
	lRet   				:= .T.

	BeginSql Alias cAliasSA1

		SELECT 	R_E_C_N_O_ AS RECSA1	,A1_NOME

		FROM 	%table:SA1% SA1

		WHERE	A1_FILIAL	= %xfilial:SA1%
			AND	(		(A1_CGC 		= %exp:cXmlCGCCl% AND A1_EST <> 'EX' )
					OR	(A1_PFISICA 	= %exp:cXmlCGCCl% AND A1_EST = 'EX' )
				)
			AND SA1.%notdel%
			
	EndSQL

	if (cAliasSA1)->( EoF() )
		lRet			:= .F.
		cMsgVld			+= "Cliente não localizado - " + cXmlCGCCl + CRLF
	Else
		cA1Nome			:= (cAliasSA1)->A1_NOME
	Endif

	(cAliasSA1)->( dbCloseArea() )

Return( lRet )	
/*/{Protheus.doc} VldSE4
			Verifica se a condição de pagamento existe na tabela SA2 
			Pequisa executada via código enviado no XML

@type       Static function
@author     Alexandre Caetano
@since      25/08/2025
@param      cXmlCndpg	,character	,código enviado no XML
			MsgVld		,character	,Mensagem de Retorno [Referência]

@return		lRet		,logical	,.t.=OK
									 .f.=False
@version 	12.1.2410
@project	CAOA
/*/
Static Function VldSE4(	cXmlCndpg	as character	,;
						cMsgVld		as character	,;
						n_Ite		as numeric		 ;
					  ) 
	Local lRet		as logical
	lRet   			:= .T.

	Default	cMsgVld	:= ""
	Default n_Ite	:= 0

	if !ExistCpo("SE4"	,cXmlCndpg	,1 )                                    
		lRet		:= .F.                                                                     
		cMsgVld		+= "Condição de Pagamento não localizada - " + cXmlCndpg + " [" + Strzero( n_Ite	,3	,0 ) + "]" + CRLF
	Endif

Return(lRet)
/*/{Protheus.doc} VldCtb
			Verifica dados contábeis 
			Dados enviados x Tabela Protheus - exemplo [dado,CTT]

@type       Static function
@author     Alexandre Caetano
@since      25/08/2025
@param      aDadosCtb	,array		,[Dados a validar,Tabela origem]
			cMsgVld		,character	,Mensagem de Retorno [Referência]

@return		lRet		,logical	,.t.=OK
									 .f.=False
@version 	12.1.2410
@project	CAOA
/*/
Static Function VldCtb(	aDadosCtb	as array		,;
						cMsgVld		as character	,; 
						n_Ite		as numeric		 ;
					  )
	Local cMsRet	as character
	Local cMsTxt	as character
	Local n_It		as numeric
	Local lRet		as logical

	default cMsgVld := ""
	default n_Ite	:= 0

	cMsRet			:= ""

	For n_It := 1 to Len( aDadosCtb )

		aDadosCtb[n_It][2] := Upper(AllTrim(aDadosCtb[n_It][2]))

		If aDadosCtb[n_It][2] $ "CT1|CTT|CTH|CTD" //.And. !ExistCpo(aDadosCtb[n_It][2] ,aDadosCtb[n_It][1] ,1)

			If aDadosCtb[n_It][2] == "CT1"
				aDadosCtb[n_It][1]	:= PadR(aDadosCtb[n_It][1]	,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
				cMsTxt	:= "CONTARAZAOCONTABILIDADEGERAL: "
			ElseIf aDadosCtb[n_It][2] == "CTT"
				aDadosCtb[n_It][1]	:= PadR(aDadosCtb[n_It][1]	,GetSX3Cache("CTT_CUSTO","X3_TAMANHO"))
				cMsTxt	:= "CENTROCUSTO: "
			ElseIf aDadosCtb[n_It][2] == "CTH"
				aDadosCtb[n_It][1]	:= PadR(aDadosCtb[n_It][1]	,GetSX3Cache("CTH_CLVL" ,"X3_TAMANHO"))
				cMsTxt	:= "CENTROLUCRO: "
			ElseIf aDadosCtb[n_It][2] == "CTD"
				aDadosCtb[n_It][1]	:= PadR(aDadosCtb[n_It][1]	,GetSX3Cache("CTD_ITEM"	,"X3_TAMANHO"))
				cMsTxt	:= "Item Contábil: "
			EndIf

			If !ExistCpo(aDadosCtb[n_It][2] ,aDadosCtb[n_It][1] ,1)
				cMsRet	+= cMsTxt + AllTrim(aDadosCtb[n_It][1]) + ", "
			EndIf

		EndIf

	Next

	If !(lRet := Empty(cMsRet))
		cMsgVld	+= "[Linha "+Strzero(n_Ite,3)+"] " + Left(cMsRet,Len(cMsRet)-2) + " - Inválido(s).|"
	EndIf

Return(lRet)
//--------------------------------
/*/{Protheus.doc} CtrlErro
			Controle de erro
@type       Static function
@author     Alexandre Caetano
@since      16/04/2025
@param      oErroArq, object, Objeto com o erro
@version 	12.1.2410
@project	
/*/
Static Function CtrlErro(oErroArq	,cRetErr)
	Local nI        := 2
    Local cLogErro  := ""

	Default cRetErr	:= ""

	If oErroArq:GenCode > 0
		cLogErro := '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + AllTrim(oErroArq:Description) + " | "
	EndIf  

	Do While (!Empty(ProcName(nI)))
		cLogErro += Trim(ProcName(nI)) + "(" + Alltrim(Str(ProcLine(nI))) + ") | " 
		nI ++
	EndDo   

	If Intransact()
		cLogErro += "Transacao desarmada | "
		Disarmtransaction()
	EndIf

	cRetErr	:= cLogErro

    BREAK

Return Nil
/*/{Protheus.doc} F01DealA
			Validação do conteúdo do campo email

@type       Static function
@author     Alexandre Caetano
@since      30/09/2025
@param      cEmail	,character	,email a ser validado
			cMsg	,character	,mensagem de retorno 	[REFERENCIA]		
@version 	12.1.2410
@project	CAOA
@return		lValido	,logical 	,.t. = Válido
@hist		Validações previstas 
				00) Tipo é caracter
				01) Tamanho mínimo/máximo (sugestão prática)    
				02) Quantidade de '@'    
				03) Posição do '@' (não pode ser primeiro nem último)
				04) Separar parte local e domínio   
				05) Caracteres permitidos (varre todo o e-mail)    
				06) Não permitir '..' (pontos consecutivos)   
				07) Ponto imediatamente antes ou depois do '@' (ex: '.@' ou '@.')   
				08) Primeiro caractere do e-mail deve ser letra ou número
				09) Parte local: não terminar com '.' ou '_' ou '-'
				10.1) Deve ter pelo menos um ponto (ex: dominio.com)
				10.2) Domínio não pode iniciar ou terminar com '.' ou '-'
				10.3) Domínio não pode conter underscore (não é permitido em nomes de host DNS)
				11) Regras específicas para provedores Gmail/Hotmail: primeiro label deve terminar em .com    
				12) E-mail completo não pode terminar com '.' ou '_'
*/
User Function F01DealA(cEmail, cMsRet)
    Local lValido      	:= .T.
    Local c           	:= ""
    Local nLen        	:= 0
    Local nQtdArroba  	:= 0
    Local nPosArroba  	:= 0
    Local cLocal      	:= ""
    Local cDomain     	:= ""
    Local i           	:= 0
    Local ch          	:= ""
    Local cAllowed    	:= "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-@"
    Local cFirstLabel 	:= ""
    Local nDot        	:= 0
	Local cMsg			:= ""

    Default cMsRet		:= ""

    // 0) Tipo e trim básico
    If ValType(cEmail) <> "C"
        cMsg 	+= "E-mail deve ser uma string." + CRLF
        lValido	:=  .F.
    EndIf

    c := AllTrim(cEmail)
    nLen := Len(c)

    If nLen == 0
        cMsg 	+= "E-mail vazio." + CRLF
       	lValido	:=  .F.
    EndIf

    // 1) Tamanho mínimo/máximo (sugestão prática)
    If nLen < 5 .Or. nLen > 254
        cMsg 	+= "Comprimento inválido (mín 5 / máx 254)." + CRLF
       	lValido	:=  .F.
    EndIf

    // 2) Quantidade de '@'
    nQtdArroba := nLen - Len(StrTran(c, "@", ""))
    If nQtdArroba <> 1
        cMsg 	+= "Deve conter exatamente 1 caracter '@'." + CRLF
        lValido	:=  .F.
    EndIf

    // 3) Posição do '@' (não pode ser primeiro nem último)
    nPosArroba := At("@", c)
    If nPosArroba <= 1 .Or. nPosArroba >= nLen
        cMsg 	+= "Posição inválida do '@'." + CRLF
        lValido	:= .F.
    EndIf

    // 4) Separar parte local e domínio
    cLocal  := SubStr(c, 1, nPosArroba - 1)
    cDomain := SubStr(c, nPosArroba + 1)

    If Len(cLocal) == 0 .Or. Len(cDomain) == 0
        cMsg 	+= "Parte local ou domínio ausente." + CRLF
        lValido	:=.F.
    EndIf

    // 5) Caracteres permitidos (varre todo o e-mail)
    For i := 1 To nLen
        ch := SubStr(c, i, 1)
        If !(ch $ cAllowed)
            cMsg 	+= "Caracter inválido detectado: '" + ch + "'." + CRLF
            lValido	:= .F.
        EndIf
    Next

    // 6) Não permitir '..' (pontos consecutivos)
    If At("..", c) > 0
        cMsg 	+= "Não é permitido ter dois pontos consecutivos '..'." + CRLF
        lValido	:= .F.
    EndIf

    // 7) Ponto imediatamente antes ou depois do '@' (ex: '.@' ou '@.')
    If SubStr(c, nPosArroba - 1, 1) == "." .Or. SubStr(c, nPosArroba + 1, 1) == "."
        cMsg 	+= "Ponto não pode ficar imediatamente antes ou depois do '@'." + CRLF
        lValido	:= .F.
    EndIf

    // 8) Primeiro caractere do e-mail deve ser letra ou número
    If !( SubStr(c,1,1) $ "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789" )
        cMsg 	+= "E-mail não pode iniciar com caractere especial." + CRLF
        lValido	:= .F.
    EndIf

    // 9) Parte local: não terminar com '.' ou '_' ou '-'
    If SubStr(cLocal, Len(cLocal), 1) $ "._-"
        cMsg += "Parte local não pode terminar com '.' ou '_' ou '-'." + CRLF
        lValido	:= .F.
    EndIf

    // 10) Validações de domínio
    // 10.1) Deve ter pelo menos um ponto (ex: dominio.com)
    If At(".", cDomain) == 0
        cMsg 	+= "Domínio deve conter pelo menos um ponto (ex: dominio.com)." + CRLF
        lValido	:= .F.
    EndIf

    // 10.2) Domínio não pode iniciar ou terminar com '.' ou '-'
    If SubStr(cDomain,1,1) == "." .Or. SubStr(cDomain, Len(cDomain), 1) == "." .Or. ;
       SubStr(cDomain,1,1) == "-" .Or. SubStr(cDomain, Len(cDomain), 1) == "-"
        cMsg 	+= "Domínio não pode iniciar/terminar com '.' ou '-'." + CRLF
        lValido	:= .F.
    EndIf

    // 10.3) Domínio não pode conter underscore (não é permitido em nomes de host DNS)
    If At("_", cDomain) > 0
        cMsg 	+= "Domínio não pode conter underscore ('_')." + CRLF
        lValido	:= .F.
    EndIf

    // 11) Regras específicas para provedores Gmail/Hotmail: primeiro label deve terminar em .com
    // pega o primeiro label do domínio (antes do primeiro ponto)
    nDot := At(".", Lower(cDomain))
    If nDot > 0
        cFirstLabel := SubStr(Lower(cDomain), 1, nDot - 1)
    Else
        cFirstLabel := Lower(cDomain)
    EndIf

    If (cFirstLabel == "gmail" .Or. cFirstLabel == "hotmail") ;
       .And. SubStr(Lower(cDomain), Len(cDomain) - 3, 4) <> ".com"
	   
        cMsg 	+= "Provedores Gmail e Hotmail devem terminar com '.com'." + CRLF
        lValido	:= .F.
    EndIf

    // 12) E-mail completo não pode terminar com '.' ou '_'
    If SubStr(c, Len(c), 1) $ "._"
        cMsg 	+= "E-mail não pode terminar com '.' ou '_'." + CRLF
        lValido	:= .F.
    EndIf

	if !Empty( cMsg )
		cMsRet	+= "Validação - e-Mail - " + cEmail + CRLF + cMsg
	Endif
	    
Return(lValido)
/*/{Protheus.doc} F01DealC
            Consulta CEP na base do Correios
            Somente retorna se CEP é válido ou inválido
            
@type       EndPoint
@author     Alexandre Caetano
@since      01/10/2025
@param      cCEP        ,character  ,CEP a consultar - sem mascara
@return		lRet		,logical	,.t.=Válido
									 .f.=inválido
@version 	12.1.2410
@project	CAOA
@hist       Result
            
            Erro
                {
                "erro": "true"
                }   

            OK
                {
                    "cep": "09726-412",
                    "logradouro": "Rua Continental",
                    "complemento": "de 881/882 ao fim",
                    "unidade": "",
                    "bairro": "Jardim do Mar",
                    "localidade": "São Bernardo do Campo",
                    "uf": "SP",
                    "estado": "São Paulo",
                    "regiao": "Sudeste",
                    "ibge": "3548708",
                    "gia": "6350",
                    "ddd": "11",
                    "siafi": "7075"
                }
/*/

User Function F01DealC( cCEP    as character    ,;                        
						cCidade	as character	,;
						cUF		as character	,;
						cMsRet  as character    ,;
						cCodMun	as character	 ;
                      )
					  
	Local aHeader		as array
    Local cUrl          as character
    Local cBody         as character
    Local cFS_DLRNETI   as character
	Local lFS_DLRNETK	as logical
    Local lRet          as logical
	Local oRest			as object
	Local oJsonRec		as object

	default cMsRet		:= 	""

    cFS_DLRNETI         	:= SuperGetMV("FS_DLRNETI"  ,.f.    ,"https://viacep.com.br/ws/")
	lFS_DLRNETK         	:= SuperGetMV("FS_DLRNETK"  ,.f.    ,.f.)
	aHeader				:= {}
    cUrl                := ""
    cBody               := ""
    lRet                := .t.
    cUrl                :=  cFS_DLRNETI + cCEP + "/json/"

	if lFS_DLRNETK

		oRest         	:= FWRest():New(cFS_DLRNETI)    
		oRest:setPath(cUrl)      

		aAdd( aHeader	,"Content-Type: application/json"	)
		
		if oRest:Get( aHeader	,cUrl ) 	
			cBody   := oRest:GetResult() 	

			if At( "ERRO" ,Upper(cBody) ) > 0 
				lRet    := .f.			
			Else
				
				oJsonRec	:= JsonObject():New()
				oJsonRec:FromJson(cBody) 

				//UF 
				if Upper( FWNoAccent( Alltrim( oJsonRec['uf'] ) ) ) == cUF
					cCodMun	:= SubStr( oJsonRec['ibge']	,3	)
				Else
					lRet    := .f.
					cMsRet	+= "UF enviada " + cUF + " não confere com o CEP " + Upper( FWNoAccent( Alltrim( oJsonRec['uf'] ) ) )
				Endif
				
			Endif
			
		Else
			lRet    := .f.		
			cMsRet	:= "Não foi possível realizar a validação do CEP - VIACEP fora do ar |"
		Endif
		
		if !lRet
			cMsRet  += "CEP inválido - " + cCEP + CRLF
		Endif

	Endif

Return(lRet)

/*/{Protheus.doc} StampFSW
            Monta carimbo Função+Data+hora para geração do LOG

@type 		static function
@author 	TOTVS
@since 		11/10/2025
@version 	12.1.2410
/*/
Static Function StampFSW()
    Local cStampFSW     as character

    cStampFSW	:= "[WS_DEALERNET " + DtoC( date() ) + " " + time() + "] "

Return(cStampFSW)

/*/{Protheus.doc} VldSE1
            Valida dados da SE1 

@type 		static function
@author 	Alexandre Caetano
@since 		09/12/2025
@version 	12.1.2410
/*/
Static Function VldSE1(	 	cXmlEmp			as character	,;
						  	cE1Pre 			as character	,; 
							cE1Num  		as character	,;
							cXmlParcel 		as character	,;
							cTpSE1			as character	 ;
					  )
	Local aRet		as array
	Local cAliasSE1	as character
	
	aRet			:= {.t.,.t.}


	cAliasSE1		:= GetNextAlias()

	BeginSQL Alias cAliasSE1
		SELECT 	SE1.R_E_C_N_O_ AS RECSE1
		FROM 	%table:SE1% SE1
		WHERE 	E1_FILIAL	= %exp:cXmlEmp%
			AND E1_PREFIXO	= %exp:cE1Pre%
			AND E1_NUM		= %exp:cE1Num%	
			AND E1_PARCELA	= %exp:cXmlParcel%
			AND E1_TIPO		= %exp:cTpSE1%
			AND SE1.%notdel%
	EndSQL

	If (cAliasSE1)->( !EoF( ) )		

		SE1->( dbGoTo( (cAliasSE1)->RECSE1 ) )

		if !Empty( SE1->E1_BAIXA ) 

			aRet[2]	:= .f.

		Endif

	Else

		aRet[1]	:= .f.

	Endif

	(cAliasSE1)->( dbCloseArea() )
	
Return( aRet )


/*/{Protheus.doc} ValidSM0
Validacao da Empresa, Filial e Divisao 
@type 		static function
@author 	Plinio Ribeiro
@since 		23/03/2026
@params		cXmlEmp	,Character	,Codigo da Empresa no XML
			cXmlFil	,Character	,Codigo da Filial  no XML
			cXmlDiv	,Character	,Codigo da Divisao no XML
			cMsgVld	,Character	,Mensagem de Erro da Validacao
@return		lRet	,Logical	,TRUE = Ajusta cFilAnt e cNumEmp; FALSE = Nao validou	
/*/
Static Function ValidSM0(cXmlEmp, cXmlFil, cXmlDiv, cMsgVld)

	Local aSM0		As Array
	Local nPos		As Numeric
	Local lRet		As Logical

	Default	cMsgVld := ""

	If (lRet := Type("cEmpAnt") == "C" .And. !Empty(cEmpAnt))
		aSM0 := FWLoadSM0()
		If (lRet := (nPos := aScan(aSM0,{|x|x[1]==cEmpAnt .And. x[3]==AllTrim(cXmlEmp) .And. x[5]==AllTrim(cXmlFil) .And. Right(x[18],4)==AllTrim(cXmlDiv)})) > 0)			
			cFilAnt := aSM0[nPos][2]
			cNumEmp := cEmpAnt + cFilAnt
		Else
			cMsgVld	+= 	"EMPRESA: " + AllTrim(cXmlEmp) +" - FILIAL: " + AllTrim(cXmlFil) + " - DIVISAO: " + AllTrim(cXmlDiv) + " Inválidas."
		EndIf
	Else
		cMsgVld	+= 	"PROTHEUS: Grupo de Empresa inválido."
	EndIf

Return lRet

/*/{Protheus.doc} fGetConta

Regra de negocio CAOA - De para necessario para em casos especificos trocar a Cont. Contabil na gravacao da tabela muro 
			
@type 		static function
@author 	Gilvan Caetano
@since 		13/04/2025
@version 	12.1.2410
/*/

User Function fGetConta(_cConta)

	Local cRetConta := ""

	Do Case
		Case Alltrim(_cConta) == "2120101005"
				cRetConta := "2120101101"
		Case Alltrim(_cConta) == "2120101006"
				cRetConta := "2120101102"
		Case Alltrim(_cConta) == "2120101004"
				cRetConta := "2120101103"
		Otherwise
			cRetConta := _cConta
	EndCase

Return cRetConta


/*/{Protheus.doc} fWaitRem

Verifica se existe o documento esta em processo de cancelamento
			
@type 		static function
@author 	Gilvan Caetano
@since 		21/10/2026
@version 	12.1.2410
/*/

Static Function fWaitRem(cNumDoc)

	Local lRet      as logical
	Local cAliasDup	as character
	
	lRet            := .T.
	cAliasDup		:= GetNextAlias()
	
	BeginSQL Alias cAliasDup

		SELECT 	ZZT.R_E_C_N_O_ AS RECZZT

		FROM 	%table:ZZT% ZZT

		WHERE ZZT_NUMDOC = %Exp:cNumDoc%
		AND ZZT_MOTOPE   = '2'          //2=Cancelamento
		AND ZZT_STAPRC  IN ('1','Z')    //1=Processado  Z=Aguarda remessa CNAB
		AND ZZT.%notdel%

	EndSQL

	if (cAliasDup)->( !Eof() )
		lRet := .F.
	EndiF

	(cAliasDup)->( dbCloseArea() )

Return lRet
