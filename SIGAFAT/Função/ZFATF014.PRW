#Include "Totvs.CH"
#Include "Protheus.ch"

/*
=====================================================================================
Programa.:              ZFATF014
Autor....:              CAOA - Evandro A Mariano dos Santos 
Data.....:              28/07/2022
Descricao / Objetivo:   Ajusta os limites de Credito
Doc. Origem:            
Solicitante:            Faturamento/Pecas
Uso......:              V.03
Obs......:              
@history    DAC Denilso - 06/04/2023	        
            GRUPO CAOA GAP FIN108 - Revitalização Credito [ Montadora ]
            Unificação Peças com Montadora
			DAC Denilso - 19/10/20256
			GAP758 - Melhoria Limite de Credito a vista e processo de calculo de limite de credito
					Montado classe para calcular 
=====================================================================================
*/
User Function ZFATF014(_cCliFat, _cTpCred, _cLoja, _lZera, _cStatusFil, _lViewLog)
Local _nRegSA1 		:= SA1->(Recno()) 		As Numeric
Local _oController 	 						As Object 
Local _oRetLC								As Object 
Local _lJob 								As Logical

Default _cCliFat	:= "" 
Default _cTpCred	:= "" 
Default _cLoja		:= ""
Default _cLoja		:= "" 
Default _lZera		:= .F. 
Default _cStatusFil	:= ""
Default _lViewLog	:= .not. IsBlind() 

	_lJob := IsBlind()
	If Empty(_cCliFat)  .And. _lViewLog
		MsgStop("Cliente não informado, não é possível processar o limite de crédito.", "Erro", 1, 0, 1)
		Return Nil
	Endif 	
	_oController 	:= ProcessaLCCliente():New()
	_oCalcula		:= _oController:CalculaLC( _cCliFat, _cTpCred, _cLoja, _cStatusFil, _lZera, _lViewLog )
	_oRetLC 		:= _oCalcula:GetJsonObject("grava")
	SA1->(DbGoto(_nRegSA1))
Return _oRetLC


//UTILIZADOS PELO DICIONí?RIO
/*/{Protheus.doc} ZF014VTC
Validação criado para ajustar valor do limite de credito quando da operação alteração inclusão
Esta funcionalidade deve ser utilizada na valiação do campo A1_XTPCRED em X3_VALID 
@param      _cCodCli 	- Codigo do cliente  
			_cLoja 		- Loja do Cliente 
			_cXtpCred	- Tipo de credito do Cliente
@return     Logico
@author     DAC Denilso
@version    12.1.17 / Superior
@project	GRUPO CAOA - GAP FIN100 - Campo Matriz Clientes (Revitalização Limite de credito)
@since      27/02/2023
/*/
User Function ZF014VTC( _cCodCli, _cLoja, _cXtpCred)
Local _lRet 		:= .T.
Local _cAliasQry 	:= GetNextAlias()
Local _nRegTab  	:= 0
Local _nReg			:= SA1->(Recno())
Local _lJob			:= IsBlind()

Default _cCodCli	:= If(Type("M->A1_COD") 	== "C",M->A1_COD	,"")
Default _cLoja		:= If(Type("M->A1_LOJA") 	== "C",M->A1_LOJA	,"")
Default _cXtpCred	:= If(Type("M->A1_XTPCRED")	== "C",M->A1_XTPCRED,"")

Begin Sequence
	//somente inclusí³o e ateração
	If !INCLUI .And. !ALTERA
		Break
	EndIf
	If Empty(_cCodCli) .Or. Empty(_cLoja) .Or. Empty(_cXtpCred)
		Break
	Endif
	//Caso não tenha limite zerar
	If _cXtpCred == "0"
		M->A1_XLC	:= 0
		M->A1_XDTLC	:= CtoD(Space(08))
		Break
	Endif
	If !ZF014VDUPL(_cCodCli, _cXtpCred, _cLoja)
		_cMsg := "Cliente ja possui registro com tipo de de credito em outra loja, não podendo existir mais de um tipo de credito por Cliente ! "
		Conout("[ZFAT014 - ZF014VTC]  Usuário "+RetCodUsr()+ CRLF + _cMsg + CRLF)
		If !_lJob
			MSGINFO( _cMsg, "[ZF014VTC] - Atenção" )
		Endif
		M->A1_XTPCRED	:= "0"
		M->A1_XLC		:= 0
		M->A1_XDTLC		:= CtoD(Space(08))
		_lRet := .F.
		Break
	Endif
	//Verificar se existe outro registro com tipo de credito
	BeginSql Alias _cAliasQry //Define o nome do alias temporário
	SELECT 	ISNULL(SA1.R_E_C_N_O_,0) NREGSA1
	FROM  %Table:SA1% SA1 
	WHERE 	SA1.A1_FILIAL 	= %xFilial:SA1% 
		AND SA1.A1_COD 		= %Exp:_cCodCli%
		AND SA1.A1_LOJA	   <> %Exp:_cLoja%	
		AND SA1.A1_XTPCRED	= %Exp:_cXtpCred%	
		AND SA1.%notDel%
	EndSql
	If (_cAliasQry)->(!Eof()) .And. (_cAliasQry)->NREGSA1 > 0
		_nRegTab := (_cAliasQry)->NREGSA1
	Endif
	//Caso não exista nenhum outro registro com esta opção de credito posso sair
	If _nRegTab == 0
		Break
	Endif
	//caso exista outro registro com este tipo de credito pego os valores do mesmo paa o atual e informo em mensagem
	//somente mostro msg para o Usuário para saber sobre mais de um registro com definição de credito
	SA1->(DbGoto( _nRegTab ))
	_cMsg := "Cliente já possui registro com este tipo de de credito na loja "+SA1->A1_LOJA+ " em relação a loja Atual "+M->A1_LOJA+" ! "
	Conout("[ZFAT014 - ZF014VTC]  Usuário "+RetCodUsr()+ CRLF + _cMsg + CRLF)
	If !_lJob
		_lRet 	:= MsgYesNo(_cMsg + CRLF + "DESEJA TROCAR A LOJA DENTENTORA DO credito ? ")
	Else
		_lRet	:= .T.
	Endif
	//Verificar se existe rotina rodando em JOB caso exista será necessí³rio ajustar as variaveis de memí³ria para tabela
	//Caso aceitou a troca da loja
	If _lRet
		M->A1_XTPCRED	:= _cXtpCred
		M->A1_XLC		:= SA1->A1_XLC
		M->A1_XDTLC		:= SA1->A1_XDTLC
		M->A1_XFPSAL 	:= SA1->A1_XFPSAL
		M->A1_XFPATR 	:= SA1->A1_XFPATR
		M->A1_XLMUSA 	:= SA1->A1_XLMUSA
		M->A1_XSTAFP 	:= SA1->A1_XSTAFP
		M->A1_XPEDFP 	:= SA1->A1_XPEDFP
		M->A1_XVALBO 	:= SA1->A1_XVALBO
		M->A1_XBLQLC 	:= SA1->A1_XBLQLC
		//M->A1_XMOTBLO	:= SA1->A1_XMOTBLO   //não alterar o motivo pois existe histí³rico para cada cliente conforme Aline
		M->A1_XFPSAL 	:= SA1->A1_XFPSAL
		M->A1_XBLQVEN	:= SA1->A1_XBLQVEN
		//Caso não aceitou volto o tipo de credito
	Else
		M->A1_XTPCRED	:= "0"
		M->A1_XLC		:= 0
		M->A1_XDTLC		:= CtoD(Space(08))
	Endif
	SA1->(DbGoto( _nReg ))
	//caso seja JOB gravar diretamente na tabela
	If _lJob .And. Type("M->A1_XTPCRED") == "C"
		SA1->A1_XTPCRED 	:=	M->A1_XTPCRED
		SA1->A1_XLC			:=	M->A1_XLC
		SA1->A1_XDTLC		:=	M->A1_XDTLC
		If _lRet
			SA1->A1_XFPSAL	:=	M->A1_XFPSAL
			SA1->A1_XFPATR 	:=	M->A1_XFPATR
			SA1->A1_XLMUSA 	:=	M->A1_XLMUSA
			SA1->A1_XSTAFP 	:=	M->A1_XSTAFP
			SA1->A1_XPEDFP 	:=	M->A1_XPEDFP
			SA1->A1_XVALBO 	:=	M->A1_XVALBO
			SA1->A1_XBLQLC 	:=	M->A1_XBLQLC
			//SA1->A1_XMOTBLO	:=	M->A1_XMOTBLO
			SA1->A1_XFPSAL 	:=	M->A1_XFPSAL
			SA1->A1_XBLQVEN	:=	M->A1_XBLQVEN
		EndIf
	Endif
End Sequence
If Select(_cAliasQry) <> 0
	(_cAliasQry)->(DbCloseArea())
	Ferase(_cAliasQry+GetDBExtension())
Endif
GetDRefresh()
Return _lRet

/*/{Protheus.doc} ZF014VDUPL
Função responsí³vel por verificar se existe outro tipo de credito cadastrado
caso exista retornará .F. Falso
@param      _cCliFat 	- Codigo do cliente  
			_cTpCred	- Tipo de credito do Cliente
			_cLoja 		- Loja do Cliente 
@return     Logico
@author     DAC Denilso
@version    12.1.17 / Superior
@project	GRUPO CAOA - GAP FIN100 - Campo Matriz Clientes (Revitalização Limite de credito)
@since      02/03/2023
/*/
Static Function ZF014VDUPL(_cCodCli, _cTpCred, _cLoja)
Local _lRet		:= .T.
Local _cAliasPesq 	:= GetNextAlias()
Begin Sequence
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário
	SELECT COUNT(SA1.R_E_C_N_O_) AS SA1TOTREG
	FROM  %Table:SA1% SA1
	WHERE SA1.A1_FILIAL 	= %XFilial:SA1%
		AND SA1.A1_COD  	= %Exp:_cCodCli%
		AND SA1.A1_LOJA	   <> %Exp:_cLoja%	
		AND SA1.A1_XTPCRED NOT IN ( '0',' ', %Exp:_cTpCred%) 
		AND SA1.%notDel%
	EndSQL
	//		AND SA1.A1_XTPCRED NOT IN ( '0 ',' ')
	//			AND SA1.A1_XTPCRED  = %Exp:_cTpCred%
	If (_cAliasPesq)->(!Eof()) .And. (_cAliasPesq)->SA1TOTREG > 0
		_lRet	:= .F.
		Break
	EndIf
End Sequence
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif
Return _lRet




