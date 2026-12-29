#INCLUDE "TOTVS.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZPECF011
Servi?o de integra??o Cadastro de Clientes 
Atualiza??o da separa??o dos or?amentos baixando conforme informa???o recebida
@author 	DAC 
@since 		20/03/2024
@version 	undefined
@param		nao utilizado
@type 		User Function
@client   	CAOA BARUERI
@return   	_aMsg - Array com retorno Json c?digo e ocorrencia
@project 	GAP136  API Cadastro de Cliente
			https://tdn.totvs.com/display/tec/DecodeUTF8
			https://jsonformatter.curiousconcept.com/  VERIFICAR SE JSON ESTA CORRETO
			https://jsonlint.com/?code=   //VALIDAR JSON
            https://jsoneditoronline.org/#left=local.sowavu  //estrutura do json
@history	16/12/2026; Joni; Merge com Produção: A1_XINTEG com a regra de Produção (CNPJ e tipo diferente de X grava X; o resto grava N)
/*/

User Function ZRESTSA1(_oJson, _cEmpFil, _cResp)
Local _aMsg		:= {}

Private _aRetMsg := ZRESTSA1Msg()   //Carregar tabela com erros
Private _aMsgRet := {}				//carregar msg de errp

Default _cEmpFil := ""
Default _cResp	 := ""

Begin Sequence
	Conout("INICIANDO FUNCIONALIDADE ZRESTSA1 em "+DtoC(Date())+" as "+Time())
	_aMsgRet 	:= {}

    If ZRESTSA1PR( @_oJson, _cEmpFil, _cResp )
		U_ZRETMsgJson("ok", "Atualizacao realizada com Sucesso !")
		_aMsg := U_ZSetMsgJson()
	Else
		_aMsg := U_ZSetMsgJson()
	Endif

End Sequence

IF Len(_aMsg) == 0 		//Prevens?o for?ar o envia da mensagem para o REST
	_aMsg := U_ZSetMsgJson()
EndIf

Conout("TERMINO FUNCIONALIDADE ZRESTSA1 em "+DtoC(Date())+" as "+Time())
Return _aMsg


/*/{Protheus.doc} ZRESTSA1PR
Recebe 		Json CLIENTE PUT 
@author 	DAC
@since 		20/03/2024
@version 	undefined
@param 		oJson
@type 		function
@ Obs		Os paremetros de token, empresa e filial ser?o enviados no cabe?alho reader Json
/*/
Static Function ZRESTSA1PR( _oJson, _cEmpFil, _cResp )
Local _cEmpresa     := ""
Local _cFilAtu      := ""
Local _lRet			:= .F.
Local _nPos
//Local _cRespLib		:= AllTrim( superGetMv( "CAOA_RES03"	, , "00000000"		) )	

Begin Sequence
	_nPos := At(",", _cEmpFil)
	
	If _nPos <= 0 
		U_ZRETMsgJson("empresa","nao informada tag empresa")
        Break
    EndIf
	
	_cEmpresa := SubsTr(_cEmpFil,1,_nPos-1)
	_cFilAtu  := SubsTr(_cEmpFil,_nPos+1)

	If Empty(_cEmpresa)
		U_ZRETMsgJson("empresa","nao informada tag empresa")
        Break
	Endif
	
	If Empty(_cFilAtu)
		U_ZRETMsgJson("filial","nao informada a filial na tag empresa")
        Break
	Endif
	
	//Verifica a existencia empresa, para n?o ficar retornando erro 5, valida se a tabela esta abertar
	If Select("SM0") > 0
		SM0->(DbSetOrder(1))  //M0_CODIGO+M0_CODFIL
		If !SM0->(DbSeek(_cEmpresa+_cFilAtu))
			U_ZRETMsgJson("empresa","Dados da empresa inconsistentes")
        	Break
		Endif
	Endif
    
	/* #Virada-2510 - INICIO

	- A partir do release 12.1.2510, a função RpcSetEnv vai gerar exceção caso seja usada em REST ou SOAP 
	  Nas requisições é necessário passar a empresa e filial separados por vírgula no tenantId (header). 
	  Comentado para manter historico.

	  Documentação: https://centraldeatendimento.totvs.com/hc/pt-br/articles/4410465974167-Cross-Segmento-TOTVS-Backoffice-Linha-Protheus-ADVPL-Abertura-de-ambiente-em-Web-Service

	//Tratar abertura da empresa conforme enviado no parametro
	If cEmpAnt <> _cEmpresa .or. cFilAnt <> _cFilAtu
    	RpcClearEnv() 
    	RPCSetType(3) 
    	If !RpcSetEnv(_cEmpresa,_cFilAtu,,,,GetEnvServer(),{ })
			U_ZRETMsgJson("ambiente","Nao foi possivel acessar ambiente")
        	Break
		Endif
	EndIf
	
	#Virada-2510 - FIM 
	*/

	// #Virada-2510 - INICIO - Tratamento a seguir para filial enviada diferente da filial corrente.
	If cEmpAnt <> _cEmpresa .or. cFilAnt <> _cFilAtu

		U_ZRETMsgJson("ambiente","A Empresa/Filial enviada na integracao esta divergente do ambiente protheus, verifique a chave PrepareIn da seção URI "+;
	                             "e indicar no campo tenantId a empresa e filial que devem ser processados no HEADER da requisição ! ")
        Break

	Endif
	//#Virada-2510 - FIM
	
	//Valida se esta cadastrado 
	/*
	If !_cResp	$ _cRespLib //.Or. ("_PRD" $ AllTrim(GetEnvServer()) .And. _cResp == STRZero(0,8))
		U_ZRETMsgJson("responsavel","Rensponsavel nao Autorizado")
        Break
	Endif
	*/
	
	//Verificar se existe cadastro fornecedor , o Gen?rico n?o sendo 
	SA2->(DbSetOrder(3))  //FILIAL + CGC
	
	// Valida os dados do oJson
	If !SA2->(DbSeek(FWxFilial("SA2")+_cResp))  //.And. _cResp <> STRZero(0,8)  //Deixar passar com tudo zero para valida?oes
		U_ZRETMsgJson("responsavel","Nao Autorizado, Falta Cadastro")
        Break
	Endif 	
	
	If !ValidOJson(@_oJson,)
		Break
	EndIf
	//processa json
	_lRet := ZRESTSA1GR(_oJson, _cEmpresa, _cFilAtu, _cResp)

End Sequence

Return _lRet

/*/{Protheus.doc} ZRESTSA1GR
Gravar dados do oJson no Cliente
@author DAC - Denilso
@since 
@version undefined
@param 
@type function
/*/
Static Function ZRESTSA1GR(_oJson, _cEmpresa, _cFilAtu, _cResp)
Local _cAliasPesq	:= GetNextAlias()
Local _lRet 		:= .F.
Local _lNovo    	:= .T.
Local _cCodSegmento := AllTrim(SuperGetMV("CMV_JSA101",.F.,"06"))  			//"06 - PADR?O"  //C?digo do Segmento Cliente
Local _cConta 		:= AllTrim(SuperGetMV("CMV_JSA102",.F.,"1120101001"))  	//Conta Contabil Padr?o
Local _cGrpTrib     //:= AllTrim(SuperGetMV("CMV_JSA103",.F.,""))  			//Grupo de Tributa??o Padr?o - Solicitado Montilha deixar em branco DAC 17/07/2024
Local _cWhere		:= ""
//Local _cGrpTrib     := AllTrim(SuperGetMV("CMV_JSA103",.F.,"FID"))  		//Grupo de Tributa??o Padr?o
Local _cGrpPec    	:= AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

Local _cLoja
Local _cCnPjCpf
Local _cTamCnPj
Local _cIERG
Local _cEndereco
Local _cMunicipio
Local _cCodMun
Local _cBloqueio
Local _cCodPais
Local _cCodBancen
Local _cContrib
Local _cReduzido
Local _cTipoCli
Local _dDataNasc
Local _cCNPJNome

Local _oSA1Mod
Local _aErro
Local _cStatus
Local _nPos
Local _aMsg
Local _aAlterado
Local _cComplemento
Private _oModel

DbSelectArea("SA1")

Begin Sequence 

	//Verifica se existe cliente cadastrado
	_cCnPjCpf	:= AllTrim(_oJson:GetJsonText("cnpjcpf"))  

	//Fun??o para retorno de c?digos, verificar se existem pais estado e municipio, indiferente do cliente ser ou nao cadastrdos estas informa??es tem que estar fornecidas corretamente
	If !ZRESTSA1Valida(_oJson, @_cCodMun, @_cMunicipio, @_cCodPais, @_cCodBancen, @_cCNPJNome)
		Break
	Endif

	If Empty(_cCnPjCpf) .Or. Len(_cCnPjCpf) < 8
		U_ZRETMsgJson("cnpjcpf","CNPJ e CPF do Cliente nao informado")
		Break
	Endif

	_cTamCnPj := Len(_cCnPjCpf)

	SA1->(dbSetOrder(3))

    If SA1->( dbSeek( xFilial("SA1")+Padr( AllTrim(_cCnPjCpf), TamSX3("A1_CGC")[1] ) ) ) //J? existe o CNPJ cadastrado, somente altera
		//Alterção Luiz Ferreira - INC0133773 - Não permite alteração dos dados do cliente
		//U_ZRETMsgJson("ok","Não é permitido alteração de cadastro de cliente")
		//Break

		_cCodCli	:= SA1->A1_COD
		_cLoja		:= SA1->A1_LOJA
		_cBloqueio  := SA1->A1_MSBLQL
		_lNovo      := .F.
		_cConta 	:= IIf(Empty(SA1->A1_CONTA),AllTrim(SuperGetMV("CMV_JSA102",.F.,"1120101001")), SA1->A1_CONTA)
		//_cContrib   := IIf(Empty(SA1->A1_CONTRIB),"1", SA1->A1_CONTRIB)
		//_cGrpTrib   := IIf(Empty(SA1->A1_GRPTRIB),AllTrim(SuperGetMV("CMV_JSA103",.F.,"FID")), SA1->A1_GRPTRIB) 
		//_cGrpTrib   := SA1->A1_GRPTRIB 

	Else
		If Select( (_cAliasPesq) ) > 0
			(_cAliasPesq)->(DbCloseArea())
		EndIf
		/*
		cQrySA1 := ""
		cQrySA1 += " SELECT TMP.A1_COD, TMP.A1_LOJA FROM ( 											"
		cQrySA1 += " 	SELECT * FROM " +  RetSQLName("SA1") +" SA1 								"
		cQrySA1 += " 	WHERE SA1.A1_FILIAL = '" + FWxFilial('SA1') + "'							"
		cQrySA1 += "    CASE WHEN _cTamCnPj = 08                                                    "
		cQrySA1 += " 	    AND SUBSTR(SA1.A1_CGC,1,8) = '" + Substring(_cCnPjCpf,1,8) + "' 		"
		cQrySA1 += " 	ELSE                                                                        "
		cQrySA1 += " 	    AND SA1.A1_CGC = '" + _cCnPjCpf + "' 	                        	    "
		cQrySA1 += " 	END                                                                         "
		cQrySA1 += " 	AND SA1.D_E_L_E_T_ = ' ' 													"
		cQrySA1 += " 	ORDER BY SA1.A1_LOJA DESC 													"
		cQrySA1 += " )TMP 																			"
		cQrySA1 += " WHERE ROWNUM = 1                                                               "	

		// Executa a consulta.
		DbUseArea( .T., "TOPCONN", TcGenQry(,,cQrySA1), _cAliasPesq, .T., .T. )

		DbSelectArea((_cAliasPesq))
		(_cAliasPesq)->(dbGoTop())  
		*/
		
		_cWhere := ''
		If Len(_cCnPjCpf) < 14
			_cWhere := "AND SA1.A1_CGC = '"+_cCnPjCpf+"' "
		Else 
			_cWhere := "AND SUBSTR(SA1.A1_CGC,1,8) = '"+SubsTr(_cCnPjCpf,1,8)+"' "
		Endif 
		_cWhere := "%"+_cWhere+"%"
		BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
			SELECT 	SA1.A1_COD 
					,MAX(SA1.A1_LOJA) AS LOJA
			FROM %Table:SA1% SA1		
			WHERE 	SA1.%notDel% 
				AND	SA1.A1_FILIAL 	=  %xFilial:SA1% 
				%Exp:_cWhere%
			GROUP BY A1_COD
		EndSql 	
		//	SUBSTR(SA1.A1_CGC,1,8) = %Exp:_cPesqCnpj%

		If (_cAliasPesq)->(Eof()) .Or. 	(_cAliasPesq)->LOJA = ' '
			_cCodCli    := GetSxeNum("SA1","A1_COD")
			_cLoja   	:= StrZero(1,Len(SA1->A1_LOJA))
			//Caso ocorra fato de localizar numera??o pois pode estar com problema no SXE 
			SA1->(dbSetOrder(1))
    		If SA1->( DbSeek( FWxFilial("SA1")+_cCodCli+_cLoja )) //J? existe o CNPJ cadastrado, somente altera
				If Select( (_cAliasPesq) ) > 0
					(_cAliasPesq)->(DbCloseArea())
				EndIf
				BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
					SELECT 	MAX(SA1.A1_COD) CODIGO  
					FROM %Table:SA1% SA1		
					WHERE 	SA1.%notDel% 
						AND	SA1.A1_FILIAL 	=  %xFilial:SA1% 
				EndSql 	
				If (_cAliasPesq)->(Eof())
					_cCodCli := StrZero(1,Len(SA1->A1_COD))
				Else 
					_cCodCli := StrZero(Val((_cAliasPesq)->CODIGO)+1,Len(SA1->A1_COD))
				Endif	
			Endif 	
		Else 
			_cCodCli	:= (_cAliasPesq)->A1_COD
			_cLoja		:= Soma1((_cAliasPesq)->LOJA)	
		Endif

		_cBloqueio  := AllTrim(SuperGetMV("CMV_JSA104",.F.,"1")) // GAP468 - Cadastro de cliente ativo, ou inativo? 1 - Inativo 2 - Ativo
		_lNovo      := .T.
		//_cContrib   := "1"   //Verificar se ? exporta??o testar quem ? contribuinte 
		//(_cAliasPesq)->(DbCloseArea())
	EndIf

	_cCnPjCpf	:= AllTrim(_oJson:GetJsonText("cnpjcpf"))  
	_cIERG 		:= AllTrim(_oJson:GetJsonText("ierg"))
	_cEndereco	:= FwNoAccent(Upper(AllTrim(_oJson:GetJsonText("endereco"))))  //+ If(!Empty(_oJson:GetJsonText("endnum")) , ", "+ AllTrim(_oJson:GetJsonText("endnum")),"" )
	_cReduzido 	:= FwNoAccent(Upper(AllTrim(_oJson:GetJsonText("reduzido"))))
	_cTipoCli 	:= Upper(AllTrim(_oJson:GetJsonText("tipocli")))
	_cGrpTrib	:= AllTrim(_oJson:GetJsonText("grupotrib"))	// GAP468 - Grupo Tributario
	/*Do Case
		Case _cGrpTrib == "02"
			_cGrpTrib := "PCD"	// GAP468 - PCD - Isenção de IPI e ICMS | PCD - Isenção de IPI e ICMS com Condutor
		Case _cGrpTrib == "03"
			_cGrpTrib := "PCI"	// GAP468 - PCD - Isenção de IPI com Condutor | PCD - Isenção de IPI
		Case _cGrpTrib == "05"
			_cGrpTrib := "TAX"	// GAP468 - Táxi - Isenção de IPI e ICMS | Taxi - Isenção de IPI
	End Case*/
	_cContrib	:= AllTrim(_oJson:GetJsonText("contribuinte"))		// GAP468 - Contribuinte
	_dDataNasc	:= SToD(AllTrim(_oJson:GetJsonText("datanascimento")))	// GAP468 - Data Nascimento
	
	//Caso nao tenha enviado nome reduzido reproduzo o nome
	If Empty(_cReduzido) .Or. _cReduzido == "NULL"
		_cReduzido 	:= FwNoAccent(Substr(Upper(AllTrim(_oJson:GetJsonText("nome"))),1,20))
	Endif
  
	_aAlterado := {}  //indica??o de altera??o do campo
	_oModel := FWLoadModel("CRMA980") //"MATA030" na antiga MATA030
	_oModel:SetOperation(If(_lNovo,MODEL_OPERATION_INSERT, MODEL_OPERATION_UPDATE))
	
	_oModel:Activate()
  
	//Pegando o model dos campos da SA1
	_oSA1Mod:= _oModel:getModel("SA1MASTER") //"MATA030_SA1" na antiga MATA030
	//_oSA1Mod:setValue("A1_COD"		, _cCodCli        									) // Codigo 
	//_oSA1Mod:setValue("A1_LOJA"		, _cLoja     
	If _lNovo
		//ZRESTSA1Alterados(	"A1_FILIAL"		, FWxFilial('SA1')									, @_oSA1Mod, @_aAlterado, _lNovo )   // Nome
		ZRESTSA1Alterados(	"A1_COD"		, _cCodCli											, @_oSA1Mod, @_aAlterado, _lNovo )   // Nome
		ZRESTSA1Alterados(	"A1_LOJA"		, _cLoja											, @_oSA1Mod, @_aAlterado, _lNovo )   // Nome
		ZRESTSA1Alterados(  "A1_MSBLQL"	 	, _cBloqueio 										, @_oSA1Mod, @_aAlterado, _lNovo )   // Bloqueio Sim / N?o   
	Endif
	ZRESTSA1Alterados(	"A1_NOME"		, FwNoAccent(Upper(AllTrim(_oJson:GetJsonText("nome"))))	, @_oSA1Mod, @_aAlterado, _lNovo )   // Nome
	ZRESTSA1Alterados(	"A1_NREDUZ" 	, _cReduzido   												, @_oSA1Mod, @_aAlterado, _lNovo )   //  Nome reduz.
	ZRESTSA1Alterados(  "A1_END"	 	, _cEndereco   												, @_oSA1Mod, @_aAlterado, _lNovo )   // Endereco
	ZRESTSA1Alterados(  "A1_BAIRRO" 	, FwNoAccent(Upper(AllTrim(_oJson:GetJsonText("bairro"))))	, @_oSA1Mod, @_aAlterado, _lNovo )   // Bairro
	_cComplemento :=  FwNoAccent(_oJson:GetJsonText("complemento"))
	If Valtype(_cComplemento) == "C" .Or. _cComplemento <>  'null' .Or. !Empty(_cComplemento)
		ZRESTSA1Alterados(  "A1_COMPLEM" 	, FwNoAccent(Upper(AllTrim(_cComplemento)))					, @_oSA1Mod, @_aAlterado, _lNovo )   // Complemento
	Endif
	ZRESTSA1Alterados(  "A1_CEP"		, AllTrim(_oJson:GetJsonText("cep"))        		, @_oSA1Mod, @_aAlterado, _lNovo )   // CEP
	ZRESTSA1Alterados(  "A1_TIPO"		, _cTipoCli    										, @_oSA1Mod, @_aAlterado, _lNovo )   // Tipo 
	ZRESTSA1Alterados(  "A1_EST"		, Upper(AllTrim(_oJson:GetJsonText("estado")))   	, @_oSA1Mod, @_aAlterado, _lNovo )   // Estado
	ZRESTSA1Alterados(  "A1_COD_MUN"	, _cCodMun     										, @_oSA1Mod, @_aAlterado, _lNovo )   // Codigo Municipio
	ZRESTSA1Alterados(  "A1_MUN"		, _cMunicipio    									, @_oSA1Mod, @_aAlterado, _lNovo )   // Municipio
	ZRESTSA1Alterados(  "A1_PAIS"		, _cCodPais    										, @_oSA1Mod, @_aAlterado, _lNovo )   // Pais         
	ZRESTSA1Alterados(  "A1_CODPAIS"	, _cCodBancen        								, @_oSA1Mod, @_aAlterado, _lNovo )   // C?digo Bacen 
	ZRESTSA1Alterados(  "A1_CGC"		, _cCnPjCpf 										, @_oSA1Mod, @_aAlterado, _lNovo )   // CNPJ/CPF            
	
	ZRESTSA1Alterados(  "A1_CODSEG"	 	, _cCodSegmento 									, @_oSA1Mod, @_aAlterado, _lNovo )   // Segmento            
	If Len(_cCnPjCpf) >= 14 .And. !Empty(_cIERG)
		ZRESTSA1Alterados(  "A1_INSCR"	, _cIERG 											, @_oSA1Mod, @_aAlterado, _lNovo )   // Inscricao Estadual            
	ElseIf !Empty(_cIERG) 
		ZRESTSA1Alterados(  "A1_RG"	 	, _cIERG 											, @_oSA1Mod, @_aAlterado, _lNovo )   // Registro Geral            
	Endif

	If Len(_cCnPjCpf) >= 14 .And. _cTipoCli <> "X"
		ZRESTSA1Alterados(  "A1_PESSOA"	, "J" 												, @_oSA1Mod, @_aAlterado, _lNovo )   // Tipo Pessoa Juridica            
	ElseIf _cTipoCli <> "X"
		ZRESTSA1Alterados(  "A1_PESSOA"	, "F" 												, @_oSA1Mod, @_aAlterado, _lNovo )   // Tipo Pessoa Fisica            
	Else   //POR ENQUANTO COLOCANDO COMO JURIDICA
		ZRESTSA1Alterados(  "A1_PESSOA"	, "J" 												, @_oSA1Mod, @_aAlterado, _lNovo )   // Tipo Pessoa Exterior            
	Endif									
	ZRESTSA1Alterados(  "A1_EMAIL"		, Lower(FwNoAccent(AllTrim(_oJson:GetJsonText("email"))))       		, @_oSA1Mod, @_aAlterado, _lNovo )   // E-Mail       
	ZRESTSA1Alterados(  "A1_DDD"		, AllTrim(_oJson:GetJsonText("ddd"))        		, @_oSA1Mod, @_aAlterado, _lNovo )   // DDD               
	ZRESTSA1Alterados(  "A1_TEL"		, AllTrim(_oJson:GetJsonText("fone"))   			, @_oSA1Mod, @_aAlterado, _lNovo )   // Fone              
	ZRESTSA1Alterados(  "A1_CONTATO"	, FwNoAccent(Upper(AllTrim(_oJson:GetJsonText("contato"))))		, @_oSA1Mod, @_aAlterado, _lNovo )   // Contato           
	ZRESTSA1Alterados(  "A1_CONTA"		, _cConta   										, @_oSA1Mod, @_aAlterado, _lNovo )   // Conta contabil               
	ZRESTSA1Alterados(  "A1_GRPTRIB"	, _cGrpTrib    										, @_oSA1Mod, @_aAlterado, _lNovo )   // Grupo de tributa??o          
	ZRESTSA1Alterados(  "A1_CONTRIB"	, _cContrib    										, @_oSA1Mod, @_aAlterado, _lNovo )   // Contribuinte Sim N?o         
	ZRESTSA1Alterados(  "A1_DTNASC"		, _dDataNasc										, @_oSA1Mod, @_aAlterado, _lNovo )   // Data Nascimento
	ZRESTSA1Alterados(  "A1_XCNPJV"		, _cCNPJNome										, @_oSA1Mod, @_aAlterado, _lNovo )   // CNPJ Nomeada
	//Merge com Produção 16/12/2026: regra de Produção, para todas as filiais. No projeto, só a filial de peças (GAP474) gravava X.
	If Len(_cCnPjCpf) >= 14 .And. _cTipoCli <> "X"
		ZRESTSA1Alterados(  "A1_XINTEG"		,"X"	        									, @_oSA1Mod, @_aAlterado, _lNovo )   // Registro Integrado S=Integra RgLog;N=Nao Integra RgLog;X=Integrado RgLog                                                                                    
	Else
		ZRESTSA1Alterados(  "A1_XINTEG"		,"N"	        									, @_oSA1Mod, @_aAlterado, _lNovo )   // Registro Integrado S=Integra RgLog;N=Nao Integra RgLog;X=Integrado RgLog                                                                                    
	EndIf
  
	//Se conseguir validar as informa??es
	_lRet := _oModel:VldData()
	If _lRet 
    	//Tenta realizar o Commit
    	_lRet := _oModel:CommitData()
	Endif	
    If !_lRet

		RollBackSX8()	

		//Busca o Erro do Modelo de Dados
    	_aErro := _oModel:GetErrorMessage()
		/*
    	//Monta o Texto que ser? mostrado na tela
    	AutoGrLog("Id do formul?rio de origem:"  + ' [' + AllToChar(_aErro[01]) + ']')
    	AutoGrLog("Id do campo de origem: "      + ' [' + AllToChar(_aErro[02]) + ']')
    	AutoGrLog("Id do formul?rio de erro: "   + ' [' + AllToChar(_aErro[03]) + ']')
    	AutoGrLog("Id do campo de erro: "        + ' [' + AllToChar(_aErro[04]) + ']')
    	AutoGrLog("Id do erro: "                 + ' [' + AllToChar(_aErro[05]) + ']')
    	AutoGrLog("Mensagem do erro: "           + ' [' + AllToChar(_aErro[06]) + ']')
   		AutoGrLog("Mensagem da solu??o: "        + ' [' + AllToChar(_aErro[07]) + ']')
    	AutoGrLog("Valor atribu?do: "            + ' [' + AllToChar(_aErro[08]) + ']')
    	AutoGrLog("Valor anterior: "             + ' [' + AllToChar(_aErro[09]) + ']')
    	//Mostra a mensagem de Erro
    	//MostraErro()
		*/
		U_ZRETMsgJson("erropad",AllTrim(FwNoAccent( AllToChar(_aErro[06])))+" | "+AllTrim(FwNoAccent( AllToChar(_aErro[04]))))
	Else 
		ConfirmSX8()
	Endif
	//Desativa o modelo de dados
	_oModel:DeActivate()
End Sequence

_aMsg 		:= {}
_aCampos	:= {}
If _lRet 
	_cStatus 	:=	"1"
	_aMsg 		:=  {"Cliente "+If(_lNovo,"Recebido","Alterado")+" com Sucesso"}
	//Indica que alterou campos
	If Len(_aAlterado) > 0 
		_cMsg 	:= "Alteracoes cadastro de Clientes Recponsavel "+_cResp+" em "+DtOC(Date())+" - "+Time()
		_cMsg 	+= CRLF
		For _nPos := 1 To Len(_aAlterado)
			_cMsg += _aAlterado[_nPos] +CRLF
		Next 
		//Adiciono para gravar msgem de altera??o
		AAdd(_aCampos,{"Z1_MSGLOG"	, Upper(_cMsg)	})
	Endif 
	//Devido estar retornando como X que ? o identificador para RGLOG SIGAPEC
	//Tem que integrar RGLOG
	If RecLock("SA1",.F.)
		//If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
		If ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
			If FieldPos("A1_XINTEG") > 0 .And. SA1->A1_XINTEG  <> "X"
				SA1->A1_XINTEG := "X"
			Endif	
		EndIf
/*		If _lNovo
			SA1->A1_CONTA	:= ""
			SA1->A1_GRPTRIB	:= ""
			SA1->A1_CONTRIB	:= ""
			SA1->A1_MSBLQL	:= "1"	//deixar bloqueado ap?s o recebimento
		Endif*/
		SA1->(MsUnlock())
	Endif 

Else 
	_cStatus 	:=	"2"
	For _nPos := 1 To Len(_aMsgRet)
		Aadd(_aMsg,_aMsgRet[_nPos,2])
	Next
Endif 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet 

//Valida campos enviados no REST
Static Function ZRESTSA1Valida(_oJson, _cCodMun, _cMunicipio, _cCodPais, _cCodBancen, _cCNPJNome)
Local _cAliasPesq   := GetNextAlias()
Local _lRet := .T.
Local _cUf			:= Upper(AllTrim(_oJson:GetJsonText("estado")))
Local _cTipoCli 	:= Upper(AllTrim(_oJson:GetJsonText("tipocli")))
Local _aRetX3 		:= RetSX3Box(GetSX3Cache("A1_TIPO", "X3_CBOX"),,,1)  //trazer op??es de tipo de clientes
Local _cEmail 		:= FwNoAccent(Lower(AllTrim(_oJson:GetJsonText("email"))))

Default _cMunicipio	:= ""
Default _cCodBancen	:= ""

Begin Sequence 
	_cCodMun	:= Upper(AllTrim(_oJson:GetJsonText("codmunicipio")))
 	_cCodPais	:= Upper(AllTrim(_oJson:GetJsonText("codpais")))
	_cCNPJNome	:= AllTrim(_oJson:GetJsonText("cnpjnomeada"))		// GAP468 - CNPJ Nomeada

	//Valido o tipo de Cliente 
	If Ascan(_aRetX3, { |x| x[2] == _cTipoCli }) == 0
		U_ZRETMsgJson("tipocli","Tipo de Cliente "+_cTipoCli+" nao localizado")
		_lRet := .F.
		Break
 	Endif

	//Valida E-mail
	If !Empty(_cEmail)
		If At("@",_cEmail) == 0 .Or. At('.',_cEmail) == 0 //(At(".com",_cEmail) == 0 .And. At(".gov",_cEmail) == 0 ) 
			U_ZRETMsgJson("email","E-mail do cliente  "+_cEmail+" informado esta invalido")
			_lRet := .F.
			Break
		Endif
	Endif

	//Verificar municipio estado e pais
	//1200013
	_cCodMun := SubsTr(_cCodMun,3,5)
	BeginSql Alias _cAliasPesq
		SELECT CC2.R_E_C_N_O_ AS NREGCC2  
		FROM %Table:CC2% CC2
       	WHERE CC2.CC2_FILIAL  	= %XFilial:CC2%
			AND CC2.CC2_CODMUN 	= %Exp:_cCodMun%
			AND CC2.CC2_EST 	= %Exp:_cUf%
		  	AND CC2.%notDel%		  
	EndSql      
	//CC2.CC2_CODMUN
	//			AND CC2.CC2_MUN 	= %Exp:_cMunicipio%
	If ( (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGCC2 == 0 ).and. _cTipoCli <> "X"  //para exterior pode estar sem municipio 
		U_ZRETMsgJson("municipio","Municipio codigo "+_cCodMun+" com estado "+_cUf+" nao localizado")
		_lRet := .F.
		Break
	Endif
	CC2->( DbGoto((_cAliasPesq)->NREGCC2 ))
	_cCodMun 	:= CC2->CC2_CODMUN
	_cMunicipio	:= CC2->CC2_MUN //Upper(AllTrim(_oJson:GetJsonText("municipio")))
	
	(_cAliasPesq)->(DbCloseArea())
	BeginSql Alias _cAliasPesq
		SELECT 	SYA.R_E_C_N_O_ AS NREGSYA 
       	FROM %table:SYA% SYA
       	WHERE SYA.YA_FILIAL  	= %XFilial:SYA%
			AND SYA.YA_CODGI 	= %Exp:_cCodPais%
		  	AND SYA.%notDel%		  
	EndSql      
	//SYA.YA_CODGI, SYA.YA_SISEXP,
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSYA == 0
		U_ZRETMsgJson("pais","Codigo do Pais "+_cCodPais+" nao localizado")
		_lRet := .F.
		Break
	Endif
	SYA->( DbGoto((_cAliasPesq)->NREGSYA) )
	_cCodPais 	:= SYA->YA_CODGI
	_cCodBancen	:= "0"+SYA->YA_SISEXP

	(_cAliasPesq)->(DbCloseArea())
	BeginSql Alias _cAliasPesq
		SELECT 	SA1.R_E_C_N_O_ AS NREGSA1 
       	FROM %table:SA1% SA1
       	WHERE SA1.A1_FILIAL  	= %XFilial:SA1%
			AND SA1.A1_CGC 		= %Exp:_cCNPJNome%
		  	AND SA1.%notDel%		  
	EndSql      
	//SYA.YA_CODGI, SYA.YA_SISEXP,
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSA1 == 0
		U_ZRETMsgJson("nomeada","Cadastro da Nomeada "+_cCNPJNome+" nao localizado")
		_lRet := .F.
		Break
	Endif
End Sequence 

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 

Return _lRet


//Verifica campos alterados no REST caso seja altera??o
Static Function ZRESTSA1Alterados( _cCampo, _xConteudo, _oSA1Mod, _aAlterado, _lNovo )
Local _lRet 		:= .T.
Local _cConteudo	:= ""
//Local _nTam 	:= _oSA1Mod:adatamodel[1]  //_oSA1Mod:GetFields()
Begin Sequence 
	//_oSA1Mod:setValue(_cCampo	, _xConteudo )              
	_oModel:setValue('SA1MASTER',_cCampo	, _xConteudo )
    //Registro novo n?o guardar altera??es
	If _lNovo
		Break 
	Endif
	//Retiro os espa?os quando caracter para n?o ocorrerem diferen?as em rela??o ao tamanho
	//_oSA1Mod:GetValue(_aField[_nPos,3])
	If ValType(_xConteudo) == "N"
		_xConteudo := AllTrim(Str(_xConteudo))
		_cConteudo := AllTrim(Str(SA1->(FieldGet(FieldPos(_cCampo)))))
	ElseIf ValType(_xConteudo) == "D"
		_xConteudo := AllTrim(DtoC(_xConteudo))
		_cConteudo := AllTrim(DtoC(SA1->(FieldGet(FieldPos(_cCampo)))))
	ElseIf ValType(_xConteudo) == "L"
		If _xConteudo
			_xConteudo := "VERDADEIRO"
		Else	
			_xConteudo := "VERDADEIRO"
		Endif 
		If SA1->(FieldGet(FieldPos(_cCampo)))
			_cConteudo := "VERDADEIRO"
		Else	
			_xConteudo := "FALSO"
		Endif 
	Else 
		_xConteudo := AllTrim(_xConteudo)
		_cConteudo := SA1->(AllTrim(FieldGet(FieldPos(_cCampo))))
	Endif 	 
	If _xConteudo <> _cConteudo
		Aadd(_aAlterado,"REGISTRO "+_cCampo+" ALTERADO ANTES : "+_cConteudo+" ALTERADO PARA : "+_xConteudo) 
	Endif 
End Sequence

Return _lRet
/*/{Protheus.doc} ValidOJson
Valida os dados do oJson
@author DAC - Denilso
@since 
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ValidOJson(_oJson, _cTipo)
Local _lRet		:= .T.
Local _aMens 	:= {}
 	//Tem a fun??o de validar os itens obrigat?rios neste caso o vabe?alho ZWSRFUN.PRW
	_aMens := U_ZVLDOBRJ(_oJson, _aRetMsg, /*_lItem*/, /*_lTodos*/)
	If Len(_aMens) > 0
	  	_aMsgRet 	:= _aMens
		_lRet		:= .F.	
	Endif
Return _lRet



/*/{Protheus.doc} ZRESTSA1Msg
//Carrega Numero do Erro para retorno
@author DAC
@since 12/11/2021
@version undefined
@param _aMsg, array, descri??o
@type function
/*/
Static Function ZRESTSA1Msg()
Local _aRet := {}
Begin Sequence
	//			Nr Ret	Tags Json			Item	Obrig	Descri??o	
	Aadd(_aRet, {100,	"ok"				, .F.	, .F., 	"Processo realizado com sucesso"})

	Aadd(_aRet, {300,	"empresa"			, .F.	, .F., 	"Empresa nao informada"})
	Aadd(_aRet, {301,	"filial"			, .F.	, .F., 	"Filial nao informada"})
	Aadd(_aRet, {302,	"token"				, .F.	, .F., 	"Token Invalido"})
	Aadd(_aRet, {303,	"ambiente"			, .F.	, .F., 	"Nao foi possivel acessar ambiente"})
	Aadd(_aRet, {304,	"responsavel"		, .F.	, .F., 	"Não Autorizado"})

	Aadd(_aRet, {400,	"cnpjcpf"			, .F.	, .T., 	"CNPJ e OU cpf COM problemas"})
	Aadd(_aRet, {401,	"nome"				, .F.	, .T., 	"Nome do Cliente com problemas"})
	Aadd(_aRet, {402,	"ierg"				, .F.	, .F., 	"Inscricao Estadual e ou R.G. com problemas"})
	Aadd(_aRet, {403,	"cep"				, .F.	, .F., 	"Cep do Cliente com problemas"})
	Aadd(_aRet, {404,	"endereco"			, .F.	, .T., 	"Endereço do Cliente com problemas"})
	Aadd(_aRet, {405,	"municipio"			, .F.	, .F., 	"Municipio do Cliente com problemas"})
	Aadd(_aRet, {406,	"estado"			, .F.	, .F., 	"Estado do Cliente com problemas"})
	Aadd(_aRet, {407,	"pais"				, .F.	, .T., 	"Pais do Cliente com problemas"})
	Aadd(_aRet, {408,	"email"				, .F.	, .F., 	"E-mail do Cliente com problemas"})
	Aadd(_aRet, {409,	"tipocli"			, .F.	, .T., 	"Tipo do Cliente com problemas"})
	Aadd(_aRet, {410,	"nomeada"			, .F.	, .F., 	"CNPJ Nomeada com problemas"})

	Aadd(_aRet, {600,	"erropad"			, .F.	, .T., 	"nao foi possivel atualizar Cliente"})
End Sequence
Return _aRet



/*

{
    "cnpjcpf" : "99999999999999",
    "nome" : "Jose Aparecido da Silva", 
    "reduzido" : "Jose", 
    "ierg" : "999999999999999000",
    "cep" : "00000000",
    "endereco" : "Rua Logradouro",
    "endnum" :  2034,
    "complemento" : "Apto 32",
    "bairro" : "Lagoa",
    "municipio" : "Ribeirao Preto",
    "estado" : "SP",
    "pais" : "Brasil",
    "ddd" : "011",
    "fone" : "9999999999",
    "email" : "joseaparecido@email.com.br",
    "contato" : "Jose Aparecido",
    "tipocli" : "F",
}

*/



/*
=====================================================================================
Programa.:              ZPECAJ01Monitor
@param 					_cStatus   	= Status que ser? gerado no SZ1 1-OK 2-Diverg?ncia 
						_cTab		= Tabela principal que esta sendo gravada na integra??o
						_cDoc   	= Numero do Documento a ser gravado, ja cont?m a s?rie 
						_cErro    	= mensagem a ser gravada podendo ser de erro e ou exito 
						_dDataIni	= data inicial da importa??o 
						_cHsIni 	= hora inicial da importa??o 
						_cJson    	= Json para importa??o
						_nErro		= numero de retorno que ocasionou erro e ou exito
Autor....:              CAOA - DAC Denilso 
Data		            14/11/2022
Descricao / Objetivo	Funcionalidade que efetuara a grava??o de dados no monitor 
Doc. Origem            	PEC020 - Monitor de Integra??es WIS
Solicitante            	CAOA
Uso              		ZWSR012
Obs
@menu       			Nao Informado
@return					_lRet 		- Verdadeiro ou falso
@history 				DAC - 	15/02/2023 
								Implementa??o de envio de campos a serem gravados para SZ1	
=====================================================================================
*/
Static Function	ZRESTSA1Monitor(_cStatus, _cTab, _cDoc, _cMens, _cErro, _dDataIni, _cHsIni, _nErro, _nReg )	
Local _cUserName := "REST ZRESTSA1"   
Local _aCampos	 := {}  //Adicionar campos a serem gravador na tabela DAC  15/02/2023 

Default _cTab 		:= "SA1"
Default _dDataIni	:= Date()
Default _cHsIni		:= Time()

	//AAdd(_aCampos,{"Z1_NTPINTG"	, "ZRESTSA1" 	})
	U_CAOAGRVM(XFilial(_cTab),;		//Filail
				_cStatus,;				//Status
				"100",;					//C?digo do Processo  REST IMPORTACAO CLIENTES                          
				/*cCodtpint*/,;			//C?digo do tipo
				Upper(_cErro),;			//Mensagem de retorno
				_cDoc,;					//Documento
				_dDataIni,;				//Data Inicio
				_cHsIni,;				//Hora Final
				Upper(_cMens),;			//Json
				If(_cStatus=="1", (_cTab)->(Recno()),0),; //Numero do Registro
				_cUserName,;			//Nome do Usu?rio na inclus?o
				_nErro,;				//Retorno c?digo
				_aCampos)				//Campos pr? definidos para gravar no SZ1 
Return Nil

/* #Virada-2510 - INICIO

 - Função comentada por manipular a variavel cEmpAnt - Não permitido 
   Foi pesquisado em todos os fontes do projeto, esta função não é chamada em nenhum lugar.
   Comentado para manter historico.

User Function ValZRESTSA1()
Local _oJson := JsonObject():new()
Local _cEmpFil := "01,2010022001"
Local _cResp := "07147427000166"
Local _cJson := '{'+;
				'   "cnpjcpf":"33038275832",'+;
				'   "nome":"DIOGO DA SILVA SOBREIRA",' +;
				'   "cep":"06333230",' +;
				'   "endereco":"FORTUNATO GRILENZONE 350",' +;
				'   "complemento":"",' +;
				'   "bairro":"PARQUE JANDAIA",' +;
				'   "codmunicipio":"3510609",' +;
				'   "estado":"SP",' +;
				'   "codpais":"105",' +;
				'   "ddd":"",' +;
				'   "fone":"",' +;
				'   "email":"ASSIS_SOBREIRA@HOTMAIL.COM",' +;
				'   "tipocli":"F",' +;
				'   "contato":"",' +;
				'   "ierg":"",' +;
				'   "reduzido":"D21 M RICARDO JAFET"' +;
				'}'
Private cEmpAnt := ""
Private cFilAnt := ""
	_oJson:fromJson(DecodeUTF8( _cJson ))  //Correto
	_aRet := U_ZRESTSA1(@_oJson, _cEmpFil, _cResp)

Return 

/* #Virada-2510 - FIM
