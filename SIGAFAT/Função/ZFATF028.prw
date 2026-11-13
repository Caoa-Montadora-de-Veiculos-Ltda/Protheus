#INCLUDE "PROTHEUS.CH" 
#include "MSGRAPHI.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE 'FONT.CH'
#INCLUDE "DIALOG.CH"
#INCLUDE 'COLORS.CH'
#INCLUDE "totvs.ch"
#INCLUDE "rwmake.ch"
#INCLUDE "TBICONN.CH"
#Include "MSMGADD.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "AvPrint.ch"
#INCLUDE "FWFILTER.CH"
#Include "PROTHEUS.CH"
#INCLUDE "TopConn.ch"

/*/{Protheus.doc} ZFATF028
@author A.Carlos
@since 	03/06/2026
@version 1.0
@return 
@obs	 
@history    Gera browse p/ Liberação de Embarque
@type function
/*/
User Function ZFATF028()
Local  _aRetper    := {}    As Array
Local  aParamBox   := {}    As Array    
Local  _oSay                As Object

Private _dDtIni     := ""
Private _dDtFim     := ""

    //Usuario = solicitante, cadastrado na tabela - DbSeek( xFilial("SZX") + cUser + UPPER(Alltrim(cRotina)) ), para não acessar
    //IF U_ZGENUSER( RetCodUsr() ,"ZFATF028" ,.T.) = .F. 
   	//   RETURN Nil
	//ENDIF
    aAdd(aParamBox,{ 1, "Emissão de  " , Date(), "D", "", "","", 50,.T.,.T.})
    aAdd(aParamBox,{ 1, "Emissão até " , Date(), "D", "", "","", 50,.T.,.T.})

    If !ParamBox(aParamBox, "Parâmetros", @_aRetPer )
        Return Nil
    EndIf

    If !IsBlind()
        FwMsgRun(,{ |_oSay| ZFATF028PR( _oSay ) }, "Selecionando dados Referente Liberação de Embarque", "Aguarde...")  
    Else 
        ZFATF028PR( )
    Endif 

Return Nil 


//Processar seleção
Static Function ZFATF028PR( _oSay )
Local   _aBrwFil    := {}
Local   _aStru      := {}  //Estrutura do Banco
Local   _nPos       := 0
Local   nStatus     := 0
Private aColumns    As Array    //Browse Columns
Private aFilter     As Array    //Filter Array
Private nOrder      As Numeric  //Order
Private aCampos     := {}
Private cIndice1    := ""
Private aSeek       := {}
Private aFieFilter  := {}
Private _cQuery     := ""
Private cAliasSQL	:= GetNextAlias()
Private oBrowse 	:= Nil
Private cCadastro 	:= "Liberacao de Embarque"
Private oDlg
Private lRet        := .T.
Private _cNomeUs    := cUserName
Private _cCodUs     := __cUserId
Private _Vez        := 1
Private _DesMot     := ""
Private _cMail      := ""
Private _Emis       := ""
Private _Ped        := ""
Private _TpV        := ""
Private _cRot       := "ZFATF028" 

Static cMark  := GetMark()
	_oSay:SetText("Aguarde preparando consulta.")
	ProcessMessage() 
 
    //Criar a tabela temporária
    //AAdd(aCampos,{"VRK" , "VRK_PEDIDO" , .T.})
 	
    AAdd(aCampos,{"SE1" , "E1_FILIAL"  , .T.})
    AAdd(aCampos,{"SD2" , "D2_PEDIDO"  , .T.})
    AAdd(aCampos,{"VRJ" , "VRJ_FORPAG" , .T.})
    AAdd(aCampos,{"VV3" , "VV3_DESCRI" , .T.})
    AAdd(aCampos,{"VRK" , "VRK_CHASSI" , .T.}) 
    AAdd(aCampos,{"VV1" , "VV1_CODMAR" , .T.})
    AAdd(aCampos,{"VX5" , "VX5_DESCRI" , .T.})
    AAdd(aCampos,{""  , "COREXT"     , "C","COR_EXTERNAI"   ,  10,  0, "@!",.T. })
    AAdd(aCampos,{"VRK" , "VRK_MODVEI" , .T.})
    AAdd(aCampos,{"SC6" , "C6_XMODVEI" , .T.})
    AAdd(aCampos,{"VRK" , "VRK_FABMOD" , .T.}) 
    AAdd(aCampos,{"SC6" , "C6_XFABMOD" , .T.}) 
    AAdd(aCampos,{"VV2" , "VV2_OPCION" , .T.})   
    AAdd(aCampos,{"SD2" , "D2_COD"     , .T.})
    AAdd(aCampos,{"SD2" , "D2_XDTEMA"  , .T.})
    AAdd(aCampos,{"VV0" , "VV0_NUMNFI" , .T.}) 
    AAdd(aCampos,{"VV0" , "VV0_SERNFI" , .T.})
    AAdd(aCampos,{"VV0" , "VV0_DATEMI" , .T.})    
    AAdd(aCampos,{"VRJ" , "VRJ_DATDIG" , .T.}) 
    AAdd(aCampos,{"VRK" , "VRK_VALTAB" , .T.})
    AAdd(aCampos,{"SF2" , "F2_VALFAT"  , .T.})
    AAdd(aCampos,{"SF2" , "F2_CHVNFE"  , .T.})
    AAdd(aCampos,{"SE1" , "E1_EMISSAO" , .T.})
    AAdd(aCampos,{"SE1" , "E1_VENCTO"  , .T.})
    AAdd(aCampos,{"SE1" , "E1_BAIXA"   , .T.})
    AAdd(aCampos,{"SE1" , "E1_VALOR"   , .T.})
    AAdd(aCampos,{"SE1" , "E1_PARCELA" , .T.})
    AAdd(aCampos,{"SE1" , "E1_SALDO"   , .T.})
    AAdd(aCampos,{"SA1" , "A1_CGC"     , .T.})
    AAdd(aCampos,{"SA1" , "A1_NOME"    , .T.})
    AAdd(aCampos,{"SA1" , "A1_MUN"     , .T.})
    AAdd(aCampos,{"SA1" , "A1_EST"     , .T.})
    AAdd(aCampos,{"SA1" , "A1_NREDUZ"  , .T.})
    AAdd(aCampos,{"SF2" , "F2_COND"    , .T.})
    AAdd(aCampos,{"SE4" , "E4_DESCRI"  , .T.})
    AAdd(aCampos,{"SD1" , "D1_NFORI"   , .T.})
    AAdd(aCampos,{"SD1" , "D1_DOC"     , .T.})
    AAdd(aCampos,{"SD1" , "D1_SERIE"   , .T.})
    AAdd(aCampos,{"SD1" , "D1_EMISSAO" , .T.}) 
    AAdd(aCampos,{"VRL" , "VRL_XFORPA" , .T.})  
   	aAdd(aCampos,{""  , "D2REGIS"    , "N","Recno SD2"     , 10, 00, /*PICTURE*/  , .F. /*não ncluir no browse*/})
 	aAdd(aCampos,{""  , "D2_XMARKFP" , "C","Selecionado "  , 02, 00, "@!"         , .F. /*não ncluir no browse*/})

    aColumns := {}
    aFilter  := {}

    For _nPos := 1 To Len(aCampos)
        If Len(aCampos[_nPos]) == 3
            _aTamSx3 := TamSX3(aCampos[_nPos,2])
            If aCampos[_nPos,Len(aCampos[_nPos])]  //Valida se a coluna irá para o Browse
                Aadd(_aBrwFil,{ RetTitle(aCampos[_nPos,2]),;    //titulo   ex: RetTitle("ZD1_DOC")	
                                aCampos[_nPos,2],;              //campo
                                _aTamSx3[03],;                  //tipo
                                _aTamSx3[01],;                  //tamanho
                                _aTamSx3[02],;                  //decimal
                                X3Picture(aCampos[_nPos,2]);    //pict
                          })  //PesqPict(aCampos[_nPos,1],aCampos[_nPos,2]);  //pict  X3Picture(aCampos[_nPos,2])
            Endif
            
            Aadd(_aStru, {aCampos[_nPos,02], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02] })

        ElseIf Len(aCampos[_nPos]) == 8
            If aCampos[_nPos,Len(aCampos[_nPos])]               //Valida se a coluna irá para o Browse
                Aadd(_aBrwFil,{ aCampos[_nPos,4],;             //titulo
                                aCampos[_nPos,2],;             //campo
                                aCampos[_nPos,3],;             //tipo
                                aCampos[_nPos,5],;             //tamanho    
                                aCampos[_nPos,6],;             //decimal
                                aCampos[_nPos,7];              //pict
                                })
            Endif
            Aadd(_aStru, { aCampos[_nPos,02], aCampos[_nPos,03], aCampos[_nPos,05], aCampos[_nPos,06] })
        Else
            MsgInfo("Erro na estrutura linha: " + Str(_nPos))      
            Return Nil     
        Endif
    Next

    //Instance of Temporary Table
    oTempTable := FWTemporaryTable():New()
    //Set Fields
    oTempTable:SetFields(_aStru)
    //Set Indexes
    oTempTable:AddIndex("INDEX1", { "VV0_NUMNFI", "VV0_SERNFI" } )
    //Create
    oTempTable:Create()
    cAliasSQL  := oTemptable:GetAlias()
    _cTable    := oTemptable:GetRealName()
    aHeadCols  :=  {}
    oBrowse    :=  NIL
    aAccounts  :=  {}

    _dDtIni := Dtos(MV_par01)
    _dDtFim := Dtos(MV_par02)
    _cQuery := " INSERT INTO "+_cTable+"                                                                                    "+(Chr(13)+Chr(10))
    _cQuery += " ("
    For _nPos := 01 To Len(_aStru)
        IF _nPos < Len(_aStru)
            _cQuery += _aStru[_nPos,1]
            _cQuery += ", "
        ELSEIF _nPos >= Len(_aStru)
             _cQuery += _aStru[_nPos,1]       
        ENDIF   
    NEXT _nPos
    _cQuery += " , D_E_L_E_T_, R_E_C_N_O_ "  
    _cQuery += " )"+ CRLF
  	_cQuery += " WITH CTE_SE1 AS (  " + CRLF
    _cQuery += "    SELECT"           + CRLF
    _cQuery += "    SE1.E1_FILIAL,  " + CRLF 
    _cQuery += "    SE1.E1_NUM,     " + CRLF 
    _cQuery += "    SE1.E1_PREFIXO, " + CRLF 
    _cQuery += "    SE1.E1_CLIENTE, " + CRLF 
    _cQuery += "    SE1.E1_LOJA,    " + CRLF 
    _cQuery += "    SE1.E1_EMISSAO, " + CRLF 
    _cQuery += "    SE1.E1_VENCTO,  " + CRLF 
    _cQuery += "    SE1.E1_BAIXA,   " + CRLF 
    _cQuery += "    SE1.E1_VALOR,   " + CRLF 
    _cQuery += "    SE1.E1_PARCELA, " + CRLF  
    _cQuery += "    SE1.E1_SALDO,   " + CRLF 
    _cQuery += "    SF2.F2_COND,    " + CRLF 
	_cQuery += "    SE4.E4_DESCRI,  " + CRLF 
	_cQuery += "    SC5.C5_XTIPVEN, " + CRLF 	
	_cQuery += "    SA1.A1_CGC,     " + CRLF  
	_cQuery += "    SA1.A1_NOME,    " + CRLF 
	_cQuery += "    SA1.A1_MUN,     " + CRLF 
	_cQuery += "    SA1.A1_EST,     " + CRLF 
	_cQuery += "    SA1.A1_NREDUZ,  " + CRLF 
	_cQuery += "    SF2.F2_VALFAT,  " + CRLF   
    _cQuery += "    SF2.F2_CHVNFE   " + CRLF 
    _cQuery += "    FROM " + RetSqlName( "SE1" ) + " SE1     "  + CRLF
  	_cQuery += "    JOIN " + RetSqlName( "SA1" ) + " SA1     "  + CRLF
  	_cQuery += "        ON  SA1.A1_FILIAL  = '          '    "  + CRLF
  	_cQuery += "        AND SA1.A1_COD     = SE1.E1_CLIENTE  "  + CRLF
  	_cQuery += "        AND SA1.A1_LOJA    = SE1.E1_LOJA     "  + CRLF
  	_cQuery += "        AND SUBSTR(SA1.A1_CGC,1,10) = '2940262200'" + CRLF
  	_cQuery += "        AND SA1.D_E_L_E_T_ = ' '             "  + CRLF
  	_cQuery += "    JOIN " + RetSqlName( "SF2" ) + " SF2     "  + CRLF  
  	_cQuery += "        ON  SF2.F2_FILIAL  = '" + FWxFilial('SF2') + "' " + CRLF 
  	_cQuery += "        AND SF2.F2_DOC     = SE1.E1_NUM      "  + CRLF
  	_cQuery += "        AND SF2.F2_SERIE   = SE1.E1_PREFIXO  "  + CRLF
  	_cQuery += "        AND SF2.F2_CLIENTE = SE1.E1_CLIENTE  "  + CRLF
  	_cQuery += "        AND SF2.F2_LOJA    = SE1.E1_LOJA     "  + CRLF
  	_cQuery += "        AND SF2.D_E_L_E_T_ = ' '             "  + CRLF
  	_cQuery += " 	JOIN " + RetSqlName( "SE4" ) + " SE4     "  + CRLF  
  	_cQuery += " 		ON  SE4.E4_FILIAL  = '" + FWxFilial('SE4') + "' " + CRLF
  	_cQuery += " 		AND SE4.E4_CODIGO  = F2_COND         "  + CRLF
  	_cQuery += " 		AND SE4.D_E_L_E_T_ = ' '  		     "  + CRLF
  	_cQuery += " 	LEFT JOIN " + RetSqlName( "SC5" ) + " SC5"  + CRLF
  	_cQuery += " 		ON  SC5.C5_FILIAL  = '" + FWxFilial('SC5') + "' " + CRLF
  	_cQuery += " 		AND SC5.C5_NUM     = SE1.E1_PEDIDO   "  + CRLF
  	_cQuery += " 		AND SC5.D_E_L_E_T_ = ' '             "  + CRLF
  	_cQuery += "    WHERE SUBSTR(SE1.E1_FILIAL,1,06) = '201002' "  + CRLF  
  	_cQuery += "      AND SE1.E1_EMISSAO BETWEEN '" + _dDtIni + "'  AND '" + _dDtFim + "' " + CRLF
  	_cQuery += "      AND SE1.E1_BAIXA   <> ' '              "  + CRLF
  	//_cQuery += "      AND SE1.E1_PEDIDO  =  SD2.D2_PEDIDO    "  + CRLF 
  	//_cQuery += "      AND SD2.D2_XMARKFP <> ' '              "  + CRLF
  	_cQuery += "      AND SE1.D_E_L_E_T_  = ' '              "  + CRLF
    _cQuery += " )  "                                           + CRLF   
    _cQuery += " SELECT  "                                      + CRLF
  	_cQuery += "    E1_FILIAL  , " + CRLF
  	_cQuery += "    D2_PEDIDO  , " + CRLF 
  	_cQuery += "    VRJ_FORPAG , " + CRLF
  	_cQuery += "    VV3_DESCRI , " + CRLF
  	_cQuery += "    VRK_CHASSI , " + CRLF   
  	_cQuery += "    VV1_CODMAR , " + CRLF  
  	_cQuery += "    VX5_DESCRI , " + CRLF
  	_cQuery += "    VX5_DESCRI AS COREXT, " + CRLF
  	_cQuery += "    VRK_MODVEI , " + CRLF   
  	_cQuery += "    C6_XMODVEI , " + CRLF   
  	_cQuery += "    VRK_FABMOD , " + CRLF    
  	_cQuery += "    C6_XFABMOD , " + CRLF    
  	_cQuery += "    VV2_OPCION , " + CRLF 
    _cQuery += "    D2_COD     , " + CRLF   
  	_cQuery += "    D2_XDTEMA  , " + CRLF
  	_cQuery += "    VV0_NUMNFI , " + CRLF    
  	_cQuery += "    VV0_SERNFI , " + CRLF
  	_cQuery += "    VV0_DATEMI , " + CRLF       
  	_cQuery += "    VRJ_DATDIG , " + CRLF    
  	_cQuery += "    VRK_VALTAB , " + CRLF
  	_cQuery += "    CTE.F2_VALFAT, " + CRLF
  	_cQuery += "    CTE.F2_CHVNFE, " + CRLF      
  	_cQuery += "    E1_EMISSAO , " + CRLF   
  	_cQuery += "    E1_VENCTO  , " + CRLF   
  	_cQuery += "    E1_BAIXA   , " + CRLF   
  	_cQuery += "    E1_VALOR   , " + CRLF   
  	_cQuery += "    E1_PARCELA , " + CRLF   
  	_cQuery += "    E1_SALDO   , " + CRLF 
  	_cQuery += "    A1_CGC     , " + CRLF   
  	_cQuery += "    A1_NOME    , " + CRLF   
  	_cQuery += "    A1_MUN     , " + CRLF   
  	_cQuery += "    A1_EST     , " + CRLF   
  	_cQuery += "    A1_NREDUZ  , " + CRLF
  	_cQuery += "    F2_COND    , " + CRLF            
  	_cQuery += "    E4_DESCRI  , " + CRLF   
  	_cQuery += "    D1_NFORI   , " + CRLF   
  	_cQuery += "    D1_DOC     , " + CRLF   
  	_cQuery += "    D1_SERIE   , " + CRLF   
  	_cQuery += "    D1_EMISSAO , " + CRLF    
  	_cQuery += "    VRL_XFORPA ,  " + CRLF
  	_cQuery += "    SD2.R_E_C_N_O_ AS D2REGIS, "                + CRLF    
    _cQuery += "    '  '               AS  D2_XMARKFP ,"        + CRLF
    _cQuery += "    ' '                AS  D_E_L_E_T_ ,"        + CRLF
    _cQuery += "    ROW_NUMBER() OVER (ORDER BY D2_FILIAL, D2_DOC, D2_SERIE,D2_CLIENTE) AS  R_E_C_N_O_ "+ CRLF    
    _cQuery += "FROM CTE_SE1"  + " CTE       "                  + CRLF     
  	_cQuery += "JOIN " + RetSqlName( "SD2" ) + " SD2         "  + CRLF  
  	_cQuery += "    ON  SD2.D2_FILIAL  = '" + FWxFilial('SD2')  + "' " + CRLF
  	_cQuery += "    AND SD2.D2_DOC     = CTE.E1_NUM          "  + CRLF
  	_cQuery += "    AND SD2.D2_SERIE   = CTE.E1_PREFIXO      "  + CRLF
  	_cQuery += "    AND SD2.D2_CLIENTE = CTE.E1_CLIENTE      "  + CRLF
  	_cQuery += "    AND SD2.D2_LOJA    = CTE.E1_LOJA         "  + CRLF
  	_cQuery += "    AND SD2.D2_XDTEMA  = ' '                 "  + CRLF    
  	_cQuery += "    AND SD2.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "SC6" ) + " SC6    "  + CRLF    
  	_cQuery += "    ON  SC6.C6_FILIAL  = SD2.D2_FILIAL       "  + CRLF
  	_cQuery += "    AND SC6.C6_NUM     = SD2.D2_PEDIDO       "  + CRLF  
  	_cQuery += "    AND SC6.C6_ITEM    = SD2.D2_ITEMPV       "  + CRLF
  	_cQuery += "    AND SC6.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "VV0" ) + " VV0    "  + CRLF  
  	_cQuery += "    ON  VV0.VV0_FILIAL = SD2.D2_FILIAL       "  + CRLF
  	_cQuery += "    AND VV0.VV0_CODCLI = SD2.D2_CLIENTE      "  + CRLF
  	_cQuery += "    AND VV0.VV0_LOJA   = SD2.D2_LOJA         "  + CRLF
  	_cQuery += "    AND VV0.VV0_SERNFI = SD2.D2_SERIE        "  + CRLF
  	_cQuery += "    AND VV0.VV0_NUMNFI = SD2.D2_DOC          "  + CRLF
  	_cQuery += "    AND VV0.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "VRK" ) + " VRK    "  + CRLF 
  	_cQuery += "    ON  VRK.VRK_FILIAL = VV0.VV0_FILIAL      "  + CRLF
  	_cQuery += "    AND VRK.VRK_NUMTRA = VV0.VV0_NUMTRA      "  + CRLF
  	_cQuery += "    AND VRK.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "VRJ" ) + " VRJ    "  + CRLF 
  	_cQuery += "    ON  VRJ.VRJ_FILIAL = VRK.VRK_FILIAL      "  + CRLF
  	_cQuery += "    AND VRJ.VRJ_PEDIDO = VRK.VRK_PEDIDO      "  + CRLF
  	_cQuery += "    AND VRJ.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "VV1" ) + " VV1    "  + CRLF
  	_cQuery += "    ON  VV1.VV1_FILIAL = ' '                 "  + CRLF  
  	_cQuery += "    AND VV1.VV1_CHASSI = SD2.D2_NUMSERI      "  + CRLF
  	_cQuery += "    AND VV1.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "VV2" ) + " VV2    "  + CRLF
  	_cQuery += " 	ON  VV2.VV2_FILIAL = VV1.VV1_FILIAL      "  + CRLF
  	_cQuery += " 	AND VV2.VV2_CODMAR = VV1.VV1_CODMAR      "  + CRLF
  	_cQuery += " 	AND VV2.VV2_MODVEI = VV1.VV1_MODVEI      "  + CRLF
  	_cQuery += " 	AND VV2.VV2_SEGMOD = VV1.VV1_SEGMOD      "  + CRLF
  	_cQuery += " 	AND VV2.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "VV3" ) + " VV3    "  + CRLF
  	_cQuery += " 	ON  VV3.VV3_FILIAL = VV0.VV0_FILIAL      "  + CRLF 
  	_cQuery += " 	AND VV3.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += " 	AND VV3.VV3_TIPVEN = COALESCE(NULLIF(TRIM(CTE.C5_XTIPVEN), ''), TRIM(VRJ.VRJ_TIPVEN)) "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "VX5" ) + " VX5    "  + CRLF
  	_cQuery += " 	ON  VX5.VX5_FILIAL = SD2.D2_FILIAL       "  + CRLF
  	_cQuery += " 	AND VX5.VX5_CHAVE  = '068'               "  + CRLF
  	_cQuery += " 	AND VX5.VX5_CODIGO = VV2.VV2_OPCION      "  + CRLF
  	_cQuery += " 	AND VX5.D_E_L_E_T_ = ' '                 "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "VRL" ) + " VRL    "  + CRLF
  	_cQuery += " 	ON  VRL.VRL_FILIAL = VRK.VRK_FILIAL      "  + CRLF
  	_cQuery += " 	AND VRL.VRL_PEDIDO = VRK.VRK_PEDIDO      "  + CRLF
  	_cQuery += " 	AND VRL.VRL_ITEPED = VRK.VRK_ITEPED      "  + CRLF
  	_cQuery += " 	AND VRL.VRL_E1NUM  = VRK.VRK_PEDIDO      "  + CRLF
  	_cQuery += " 	AND VRL.VRL_E1PARC = CTE.E1_PARCELA      "  + CRLF
  	_cQuery += " 	AND VRL.VRL_E1PREF = 'PVM'               "  + CRLF
  	_cQuery += " 	AND VRL.D_E_L_E_T_ = ' '	             "  + CRLF
  	_cQuery += "LEFT JOIN " + RetSqlName( "SD1" ) + " SD1    "  + CRLF
  	_cQuery += "    ON  SD1.D1_FILIAL  = SD2.D2_FILIAL       "  + CRLF
  	_cQuery += "    AND SD1.D1_TIPO    = 'D'                 "  + CRLF
  	_cQuery += "    AND SD1.D1_NFORI   = SD2.D2_DOC          "  + CRLF
  	_cQuery += "    AND SD1.D1_SERIORI = SD2.D2_SERIE        "  + CRLF
  	_cQuery += "    AND SD1.D_E_L_E_T_ = ' '                 "  + CRLF

   //_cQuery += "     COALESCE(VRK.VRK_PEDIDO, '   ') AS VRK_PEDIDO, " + CRLF
 
	_oSay:SetText("Aguarde Selecionando dados...")
	ProcessMessage() 

    nStatus := TCSqlExec(_cQuery)

    If (nStatus < 0)
        MsgStop("TCSQLError() " + TCSQLError(), "Registros ")
        Return Nil
    Endif
    
    (cAliasSQL)->(DbGoTop())
	If (cAliasSQL)->(Eof())
		MSGINFO( "Não existe dados para esta solicitação", "Atenção" )
        Return Nil
	Endif

    DbSelectArea(cAliasSQL)

    If !(cAliasSQL)->(Eof())
            //aAdd(aSeek,{"NF"	        ,{{ ""    ,"C"    ,009    ,000    ,"NOTA"    ,"@!"   }} } )
            oBrowse:= FWMarkBrowse():New()
            oBrowse:SetFieldMark( 'D2_XMARKFP' ) //Indica o campo que deverá ser atualizado com a marca no registro
	        oBrowse:SetMark( cMark , cAliasSQL, 'D2_XMARKFP') //cMark, cAlias, cField 
            oBrowse:SetDescription(cCadastro) //Titulo da Janela
            oBrowse:SetAlias(cAliasSQL) //Indica o alias da tabela que será utilizada no Browse TRB
            oBrowse:oBrowse:SetUseFilter(.T.) //Habilita a utilização do filtro no Browse
            oBrowse:oBrowse:SetFixedBrowse(.T.)
            //oBrowse:OptionReport(.F.) //Disable Report Print
            //oBrowse:SetColumns(_aStru)
            oBrowse:SetWalkThru(.F.) //Habilita a utilização da funcionalidade Walk-Thru no Browse
            oBrowse:SetAmbiente(.T.) //Habilita a utilização da funcionalidade Ambiente no Browse
            oBrowse:SetTemporary(.T.) //Indica que o Browse utiliza tabela temporária
            //oBrowse:oBrowse:SetSeek(.T.,aSeek) //Habilita a utilização da pesquisa de registros no Browse
            oBrowse:oBrowse:SetFilterDefault("") //Indica o filtro padrão do Browse
            oBrowse:DisableDetails()

            //Permite adicionar legendas no Browse
            //oBrowse:AddLegend("TR_ST=='S'","GREEN" 	,"Enviado")
            //oBrowse:AddLegend("TR_ST==' '","white"  ,"Liberado")
          
            oBrowse:AddButton("Enviar por e-mail..."	  , { || ZFATF028G()},,,, .F., 2 )
	        oBrowse:AddButton("Fechar"		, { || MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)

            For _nPos := 1 To Len(_aBrwFil)
   	        	oBrowse:SetColumns(MontaColunas(_aBrwFil[_nPos,2],;     //_cCampo
   	        									_aBrwFil[_nPos,1],;     //_cTitulo
   	        									_nPos,;                 //_nArrData
   	        									_aBrwFil[_nPos,6],;     //_cPicture
   	        									 ,;                     //_nAlign
   	        									_aBrwFil[_nPos,4],;     //_nSize
   	        									_aBrwFil[_nPos,5],;     //_nDecimal
   	        									_aBrwFil[_nPos,3],;     //_cTipo
                                                ,;                      //_cCombo
                                                ))     //Edita campo
            Next   

        oBrowse:Activate()
    Else
        Alert("Não existem solicitações para o processamento com os parâmetros informados, revise os parâmetros!.")
    EndIf

//oBrowse:Refresh(.T.)
    
Return Nil  

/*
=====================================================================================
Programa.:              ZFATF028G
Autor....:              A. Oliveira
Data.....:              20/10/2020
Descricao / Objetivo:   
Doc. Origem:            
Solicitante:            Faturamento
Uso......:              
Obs......:
=====================================================================================
*/
Static Function ZFATF028G()
Local nJanAltu := 430      
Local nJanLarg := 650
Local cMark    := oBrowse:Mark()
Local lOk           := .F.
Local cNota         := ""                  
Local cSerie        := ""
Local dEmis         := STOD("  /  /    ")
Local cChassi       := ""
Local cDescri       := ""
Local cPedido       := ""
Local cTPVenda      := "" 
Local cUpdate       := ""
Local i 
Local aSizeAut      := MsAdvSize(,.F.,400)
Local cAba1			:= "Titulos Liquidados"
Local cTabela1		:= "Relação de Titulos Liquidados"
Local oFWMsExcel
//Local oExcel 
Private cArquivo	:= 'C:\temp\'+'Embarque'+SUBSTRING(dtoc(date()),1,2)+SUBSTRING(dtoc(date()),4,2)+SUBSTRING(dtoc(date()),9,2)+'_'+SUBSTRING(time(),1,2) +SUBSTRING(time(),4,2) +'.xml'
// GetTempPath()+'Embarque'+SUBSTRING(dtoc(date()),1,2)+SUBSTRING(dtoc(date()),4,2)+SUBSTRING(dtoc(date()),9,2)+'_'+SUBSTRING(time(),1,2) +SUBSTRING(time(),4,2) +'.xml'

Private __cArqTxt   := "SPOOL\TESTE05.XML"         //"\spool\JSON_ZWSR013_" + cValToChar(ThreadID()) + ".txt"
Private aAttach     := {}
Private aRadio      := {}
Private _aObsQ      := {}
Private aEnvMail    := {}
Private cEmail      := ""
Private lMail       := .F.
Private _aArea      := GetArea()
Private cHtml       := ""
aObjects := {}
AAdd( aObjects, { 0,    41, .T., .F. } )
AAdd( aObjects, { 100, 100, .T., .T. } )
AAdd( aObjects, { 0,    75, .T., .F. } )
aInfo := { aSizeAut[ 1 ], aSizeAut[ 2 ], aSizeAut[ 3 ], aSizeAut[ 4 ], 3, 3 }
aPosObj := MsObjSize( aInfo, aObjects )
aPosGet := MsObjGetPos(aSizeAut[3]-aSizeAut[1],305,;
                       {{10,40,95,140,200,234,268,200,225,260,285,260},;
                        {10,40,111,140,223,268,63},;
                        {5,70,160,205,295},;
                        {6,34,200,215},;
                        {6,34,80,113,160,185},;
                        {6,34,245,268,260},;
                        {10,50,150,190},;
                        {273,130,190},;
                        {8,45,80,103,139,173,200,235,270},;
                        {133,190,144,190,289,293},;
                        {142,293,140},;
                        {9,47,188,148,9,146} } )

    DEFINE MSDIALOG oDlgSCt TITLE cCadastro+" informe o email" FROM 000, 000 TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL
    
    @ 036,007 SAY "E-mail" OF oDlgSCt PIXEL SIZE 050,006
    @ 033,0060 GET oEMail VAR cEMail MEMO when .T.  SIZE 240,026 PIXEL OF ODLG 

    @ 070,170  BUTTON oBtnSair PROMPT "Confirmar" SIZE 60, 014 OF oDlgSCt ACTION (lOk := .T. ,oDlgSCt:End()) PIXEL 
    @ 070,240  BUTTON oBtnSair PROMPT "Sair"      SIZE 60, 014 OF oDlgSCt ACTION (lOk := .F. ,oDlgSCt:End()) PIXEL

    ACTIVATE MSDIALOG oDlgSCt CENTERED
    
    (cAliasSQL)->( DbSetOrder(1) )
    (cAliasSQL)->(dbGoTop())
    While !(cAliasSQL)->(Eof())

        If oBrowse:IsMark(cMark)   //Se diferente de vazio, é porque foi marcado

            lOk := .T.
        
            cNota     := (cAliasSQL)->VV0_NUMNFI
            cSerie    := (cAliasSQL)->VV0_SERNFI
            cCHASSI   := (cAliasSQL)->VRK_CHASSI
            cDescri   := (cAliasSQL)->VX5_DESCRI
            dEmis     := (cAliasSQL)->VRJ_DATDIG
            cPedido   := (cAliasSQL)->D2_PEDIDO
            //cTpVenda  := (cAliasSQL)->TR_TPVENDA
            cNome     := (cAliasSQL)->A1_NOME   //Recusado por: " + _cCodUs + " - " + _cNomeUs + " Data: " + DTOC(Date()) + " Hora: " + Time()
            cNomeRed  := (cAliasSQL)->A1_NREDUZ
            nCNPJ     := (cAliasSQL)->A1_CGC
            ND2RECO   := (cAliasSQL)->D2REGIS
     
            IF lOk .AND. !Empty(cEmail) 
            
                        		// Criando o objeto que ir· gerar o conte?do do Excel.
		oFWMsExcel := FWMSExcelEx():New()

		// Aba 01
		oFWMsExcel:AddworkSheet(cAba1) // N„o utilizar n?mero junto com sinal de menos. Ex.: 1-.

		// Criando a Tabela.
		oFWMsExcel:AddTable( cAba1	,cTabela1	)

		// Criando Colunas.
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Num. Pedido"					,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Rede"				            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Chassi"			            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Opcional"			            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Descr. Opcional"	            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Descr. Cor Externa"           ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Modelo"                       ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Ano Fabr/Mod"                 ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Numero NF"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Serie NF"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Emissão Pedido"            ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Vlr Tabela"                   ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Vlr Faturado"                 ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Chave NF"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1 ,cTabela1   ,"Dt Emissão Nota Fiscal"       ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cond. Pagto"                  ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Desc. Cond. Pagto"            ,1	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Forma. Pagto"                 ,2	,1	,.F.	) // Center - Texto
//        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Desc. Forma. Pagto"           ,1	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Emissão Tit."              ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Vencimento Tit."           ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Baixa Financeira"          ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Valor Tit."                   ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Parcela"                      ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Saldo"                        ,3	,2	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"CPF/CNPJ"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome"                         ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Municipio"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Estado"                       ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Devolução"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"NF Devolucao"                 ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Serie NF Devolução"           ,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Data NF Devolução"            ,2	,4	,.F.	) // Center - Data
//		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cód. Marca"                   ,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome Fantasia"                ,2	,1	,.F.	) // Center - Texto

		oFWMSExcel:AddRow( cAba1	,cTabela1	,{ 	    (cAliasSQL)->D2_PEDIDO ,;   //--Num. Pedido
														(cAliasSQL)->VV3_DESCRI,;    //--Rede
                                                        (cAliasSQL)->VRK_CHASSI,;    //--Chassi
                                                        (cAliasSQL)->VV2_OPCION,;    //--Opcional	
                                                        (cAliasSQL)->VX5_DESCRI,;    //--Descr. Opcional	
                                                        (cAliasSQL)->COREXT,;        //--Descr. Cor Externa
                                                        IIF(!Empty( (cAliasSQL)->VRK_MODVEI ) , (cAliasSQL)->VRK_MODVEI , (cAliasSQL)->C6_XMODVEI ) ,;    //--Modelo           
                                                        IIF(!Empty( (cAliasSQL)->VRK_FABMOD ) , (cAliasSQL)->VRK_FABMOD , (cAliasSQL)->C6_XFABMOD ) ,;    //--Ano Fabr/Mod
                                                        (cAliasSQL)->VV0_NUMNFI,;    //--Numero NF             
                                                        (cAliasSQL)->VV0_SERNFI,;    //--Serie NF                
                                                        IIF( Empty(  (cAliasSQL)->VV0_DATEMI ) , "",  (cAliasSQL)->VV0_DATEMI ),;
                                                        (cAliasSQL)->VRK_VALTAB,;    //--Vlr Tabela
                                                        (cAliasSQL)->F2_VALFAT,;     //--Vlr Faturado
                                                        (cAliasSQL)->F2_CHVNFE,;     //--Chave NF
                                                        IIF( Empty( (cAliasSQL)->E1_EMISSAO ) , "", (cAliasSQL)->E1_EMISSAO ) ,;
                                                        (cAliasSQL)->VRJ_FORPAG,;
                                                        (cAliasSQL)->E4_DESCRI,;
														(cAliasSQL)->VRL_XFORPA,;
                                                        IIF( Empty( (cAliasSQL)->E1_EMISSAO ) , "",  (cAliasSQL)->E1_EMISSAO ) ,;    //--Dt Emiss„o Tit.
                                                        IIF( Empty( (cAliasSQL)->E1_VENCTO  ) , "",  (cAliasSQL)->E1_VENCTO  ) ,;    //--Dt Vencimento Tit.
                                                        IIF( Empty( (cAliasSQL)->E1_BAIXA   ) , "",  (cAliasSQL)->E1_BAIXA   ) ,;    //--Dt Baixa Financeira  
                                                        (cAliasSQL)->E1_VALOR,;       //--Valor Tit.
                                                        (cAliasSQL)->E1_PARCELA,;     //--Parcela
                                                        (cAliasSQL)->E1_SALDO,;       //--Saldo
                                                        (cAliasSQL)->A1_CGC,;         //--CPF/CNPJ
                                                        (cAliasSQL)->A1_NOME,;        //--Nome
                                                        (cAliasSQL)->A1_MUN,;         //--Municipio
                                                        (cAliasSQL)->A1_EST,;         //--Estado
                                                        IIF( !Empty( (cAliasSQL)->D1_NFORI ), "Sim", "Não" ),;  //--DevoluÁ„o
                                                        (cAliasSQL)->D1_DOC,;         //--NF Devolucao
                                                        (cAliasSQL)->D1_SERIE,;       //--Serie NF Devolucao
														IIF( Empty( (cAliasSQL)->D1_EMISSAO ) , "", (cAliasSQL)->D1_EMISSAO ) ,;
 														(cAliasSQL)->A1_NREDUZ })     //--Nome Fantasi
                                                        //IIF( Empty( DtoC(StoD( (cAliasSQL)->VV0_DATEMI ) )), "", DtoC(SToD( (cAliasSQL)->VV0_DATEMI ) )),;    //--Dt Emiss„o Pedido
                                                        //IIF( Empty( DtoC(SToD( (cAliasSQL)->E1_EMISSAO ) )), "", DtoC(SToD( (cAliasSQL)->E1_EMISSAO ) )),;  //--Dt Emiss„o Nota Fiscal
                                                        //IIF( Empty( DtoC(SToD( (cAliasSQL)->E1_EMISSAO ) )), "", DtoC(SToD( (cAliasSQL)->E1_EMISSAO ) )),;    //--Dt Emiss„o Tit.
                                                        //IIF( Empty( DtoC(SToD( (cAliasSQL)->E1_VENCTO  ) )), "", DtoC(SToD( (cAliasSQL)->E1_VENCTO  ) )),;    //--Dt Vencimento Tit.
                                                        //IIF( Empty( DtoC(SToD( (cAliasSQL)->E1_BAIXA   ) )), "", DtoC(SToD( (cAliasSQL)->E1_BAIXA   ) )),;    //--Dt Baixa Financeira  
                                                       //IIF( Empty( DtoC(SToD( (cAliasSQL)->D1_EMISSAO ) )), "", DtoC(SToD( (cAliasSQL)->D1_EMISSAO ) )),;    //--Dt NF Devolucao

                                                        //(cAliasSQL)->VV0_CODMAR,;  --CÛd. Marca não encontrei
														//(cAliasSQL)->DESCRI,;  //dESCONHEÇO                                                      

                // Ativando o arquivo e gerando o xml.
                oFWMsExcel:Activate()
                oFWMsExcel:GetXMLFile(cArquivo)

                //Abrindo o excel e abrindo o arquivo xml
                oExcel := MsExcel():New()
                oExcel:WorkBooks:Open(cArquivo)
                oExcel:SetVisible(.T.)
                oExcel:Destroy()

                oFWMsExcel:DeActivate()
                FreeObj(oFWMsExcel)
        
    //Abrindo o excel e abrindo o arquivo xml
    //oExcel := MsExcel():New()
    //oExcel:WorkBooks:Open(cArquivo)
    //oExcel:SetVisible(.T.)
    //oExcel:Destroy()
     
                
                Grv_email(cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ, cArquivo)
                lMail := .T.
            EndIf

            RecLock( cAliasSQL, .F. )
                (cAliasSQL)->D2_XMARKFP := '  '
            MsUnlock()

        ENDIF

        (cAliasSQL)->( dbSkip() )

    EndDo

//Envia e-mail
If lMail

    //Chamada para gerar o relatório com a planilha total = TRB
    //ZFATR028A()   

    
    For i := 1 to len(aEnvMail)

        //cObs    := ""
        cMail   := aEnvMail[i][1]
        _cRot   := aEnvMail[i][10]
        /*cNota   := aEnvMail[i][4] + aEnvMail[i][5]
        _DesMot := aEnvMail[i][9]
        _Emis   := aEnvMail[i][6]
        _Ped    := aEnvMail[i][7]
        _TpV    := aEnvMail[i][8]
        x       := i
        y       := i
        cSC     := aEnvMail[y][11]*/ 

        //Dispara o email
        U_ZGENMAIL(	cMail , , cCadastro, cHtml, cArquivo,  ,  ,_cRot , , )   //Parâmetro 05 = Anexos
 	//			  (cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,Rotina,	Observação	, cReplyTo	)

        cUpdate := " UPDATE " + RetSqlName("SD2")
        cUpdate += " SET D2_XDTEMA = '" + DToS(dDataBase) + "' "   
        cUpdate += " WHERE R_E_C_N_O_ = " + cValToChar(nD2Reco)

        nStatus := TCSqlExec(cUpdate)
        If nStatus < 0
            UserException("Erro ao executar UPDATE: " + TCSqlError())
        EndIf

    Next i

    IF lOk 
        MsgInfo("Processamento realizado com sucesso!!")
        CloseBrowse()    
    ENDIF

Endif

Return()


/*
=====================================================================================
Programa.:              Grv_email
Autor....:              A. Oliveira
Data.....:              03/06/2026
Descricao / Objetivo:   
Doc. Origem:                  
Solicitante:            Faturamento
Uso......:              U_ZFATF028
Obs......:
=====================================================================================
*/ 
Static Function Grv_email(cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ, cArquivo)

    AADD(_aObsQ,{cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ})

    //If File(cArquivo) //--Verifica existencia do arquivo __cArqTxt
    //    AADD(aAttach, cArquivo)   //__cArqTxt
    //EndIf

    // 1. Montagem do HTML
    cHtml += "<html>"
    cHtml += "<head>"
    cHtml += "  <style>"
    cHtml += "      body { font-family: Arial, sans-serif; color: #333; }"
    cHtml += "      h2 { color: #0056b3; }"
    cHtml += "      table { border-collapse: collapse; width: 100%; }"
    cHtml += "      th, td { border: 1px solid #dddddd; text-align: left; padding: 8px; }"
    cHtml += "      th { background-color: #f2f2f2; }"
    cHtml += "  </style>"
    cHtml += "</head>"
    cHtml += "<body>"
    cHtml += "  <h2>Olá, tudo bem?</h2>"
    cHtml += "  <p>Este é um e-mail automático enviado pelo <b>Protheus - </b>" + cCadastro + ".</p>"
    cHtml += "  <p>Confira a tabela em anexo.</p>"
    cHtml += "  <br>"
    cHtml += "  <p>Atenciosamente,<br><i>Setor de TI</i></p>"   
    cHtml += "</body>"
    cHtml += "</html>"

    //if _Vez = 1
    //    cEMail +=  Chr(13) + Chr(10) + "<br/> Nota: " + cNota + " - " + cSerie + " " + cDescri + Chr(13) + Chr(10)
    //else
    //    cEMail =  "<br/> Nota: " + cNota + " " + cSerie + " " + cDescri
    //Endif

    //_Vez ++

    aadd(aEnvMail,{ cEMail;             //01
                    , Alltrim(cCHASSI); //02
                    , cCadastro;        //03
                    , cHtml;            //04
                    , cSerie;           //05
                    , dEmis;            //06
                    , cPedido;          //07
                    , cTpVenda;         //08
                    , cNome;            //09
                    , cNomeRed;         //10
                    , nCNPJ;            //11
                    , cArquivo } )      //13

Return()


/*
=====================================================================================
Programa.:              ZFATR028A
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              26/02/20
Descricao / Objetivo:   Relatorio de Faturamento x Titulos Pendentes
Doc. Origem:            
Solicitante:            Comercial
Uso......:              
Obs......:
=====================================================================================
*/
Static Function ZFATR028A() 
    Local lRet          := .F.
    Local cExtens       := "Arquivo XML | *.XML"
	Local cTitulo	    := "Escolha o caminho para salvar o arquivo!"
	Local cMainPath     := "\"
	Local cArquivo	    := ""
	Private bVldDt      := {|| lRet := Empty(MV_PAR06) .And. Empty(MV_PAR08),; 
                            IIF( !lRet,; 
                            ( MV_PAR01 :=  CtoD(''),; 
                              MV_PAR02 :=  CtoD('') ),;
                            Nil ),;
                            lRet }
    
    Private bVldCli     := {|| lRet := Empty(MV_PAR06) .And. Empty(MV_PAR08),; 
                            IIF( !lRet,; 
                            ( MV_PAR03 :=  Space( TamSX3('A1_COD')[1] ) ),;
                            Nil ),;
                            lRet }

    Private bVldLoj     := {|| lRet := Empty(MV_PAR06) .And. Empty(MV_PAR08),; 
                            IIF( !lRet,; 
                            ( MV_PAR04 :=  Space( TamSX3('A1_LOJA')[1] ) ),;
                            Nil ),;
                            lRet }

    Private aRet        := {}

    cArquivo := GetTempPath() + "ZFISR018.xml"  //cGetFile(cExtens,cTitulo,,cMainPath,.F.)
    If !Empty(cArquivo)
        Processa({|| zRel028A(cArquivo)},"Gerando Relatório de Titulos Liquidados..."	)
    EndIf

Return()


/*
=====================================================================================
Programa.:              zRel028A
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              26/02/2020
Descricao / Objetivo:   Gera Excel 
Doc. Origem:            
Solicitante:            Comercial
Uso......:              ZFATF028
Obs......:
=====================================================================================
*/
Static Function zRel028A(cArquivo)
	Local cAba1			:= "Titulos Liquidados"
	Local cTabela1		:= "Relação de Titulos Liquidados"
	Local oFWMsExcel
	Local oExcel

/*
If !ApOleClient( "MSExcel" )
    MsgAlert( "Microsoft Excel n„o instalado!!" )
    Return
EndIf
*/

 	(cAliasSQL)->(dbGoTop())
	If (cAliasSQL)->(!Eof())
	
		// Criando o objeto que ir· gerar o conte?do do Excel.
		oFWMsExcel := FWMSExcelEx():New()

		// Aba 01
		oFWMsExcel:AddworkSheet(cAba1) // N„o utilizar n?mero junto com sinal de menos. Ex.: 1-.

		// Criando a Tabela.
		oFWMsExcel:AddTable( cAba1	,cTabela1	)

		// Criando Colunas.
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Num. Pedido"					,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Rede"				            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Chassi"			            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Opcional"			            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Descr. Cor Externa"           ,2	,1	,.F.	) // Center - Texto        
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Modelo"                       ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Ano Fabr/Mod"                 ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Numero NF"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Serie NF"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Emissão Pedido"            ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Vlr Tabela"                   ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Vlr Faturado"                 ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Chave NF"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1 ,cTabela1   ,"Dt Emissão Nota Fiscal"       ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cond. Pagto"                  ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Desc. Cond. Pagto"            ,1	,1	,.F.	) // Center - Texto        
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Forma. Pagto"                 ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Desc. Forma. Pagto"           ,1	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Emissão Tit."              ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Vencimento Tit."           ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Baixa Financeira"          ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Valor Tit."                   ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Parcela"                      ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Saldo"                        ,3	,2	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"CPF/CNPJ"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome"                         ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Municipio"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Estado"                       ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Devolução"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"NF Devolucao"                 ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Serie NF Devolução"           ,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Data NF Devolução"            ,2	,4	,.F.	) // Center - Data
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cód. Marca"                   ,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome Fantasia"                ,2	,1	,.F.	) // Center - Texto
//        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Descr. Opcional"	            ,2	,1	,.F.	) // Center - Texto
		While (cAliasSQL)->(!EoF())

			oFWMSExcel:AddRow( cAba1	,cTabela1,{ D2_PEDIDO,;     //--Num. Pedido
													VV3_DESCRI,;    //--Rede
													VRK_CHASSI,;    //--Chassi
													VV2_OPCION,;    //--Opcional	
													VRK_MODVEI,;    //--Modelo           
													C6_XFABMOD,;    //--Ano Fabr/Mod
													COREXT,;        //--Descr. Cor Externa
													VV0_NUMNFI,;    //--Numero NF             
													VV0_SERNFI,;    //--Serie NF                
													Dtoc(VRJ_DATDIG),;//--Dt Emiss„o Pedido
													VRK_VALTAB,;    //--Vlr Tabela
													F2_VALFAT,;     //--Vlr Faturado
													F2_CHVNFE,;     //--Chave NF
													Dtoc(VV0_DATEMI),;//--Dt Emiss„o Nota Fiscal
													F2_COND,;       //--Cond Pgto
													E4_DESCRI,;     //--Descricao Cond Pgto
        											VRJ_FORPAG,;    //--Forma Pgto 
													VRL_XFORPA,;    //--Descricao Forma Pgto
													Dtoc(E1_EMISSAO),;//--Dt Emiss„o Tit.
													Dtoc(E1_VENCTO),;//--Dt Vencimento Tit.
													Dtoc(E1_BAIXA),;//--Dt Baixa Financeira  
													E1_VALOR,;      //--Valor Tit.
													E1_PARCELA,;    //--Parcela
													E1_SALDO,;      //--Saldo
													A1_CGC,;        //--CPF/CNPJ
													A1_NOME,;       //--Nome
													A1_MUN,;        //--Municipio
													A1_EST,;        //--Estado
													D1_NFORI,;      //--DevoluÁ„o
													D1_DOC,;        //--NF Devolucao
													D1_SERIE,;      //--Serie NF Devolucao
													Dtoc(D1_EMISSAO),;    //--Dt NF Devolucao
													VV1_CODMAR,;    //--CÛd. Marca
													A1_NREDUZ })    //--Nome Fantasia
			(cAliasSQL)->(DbSkip())
		END
													//TR_DESCTES,; 
													//TR_DESCOPC,;   //--Descr. Opcional 
		// Ativando o arquivo e gerando o xml.
		oFWMsExcel:Activate()
		oFWMsExcel:GetXMLFile(cArquivo)

		oFWMsExcel:DeActivate()
		FreeObj(oFWMsExcel)

		// Abrindo o excel e abrindo o arquivo xml.
		oExcel := MsExcel():New()           // Abre uma nova conex„o com Excel.
		oExcel:WorkBooks:Open(cArquivo)     // Abre uma planilha.
		oExcel:SetVisible(.F.)              // Visualiza a planilha.
		oExcel:Destroy()                    // Encerra o processo do gerenciador de tarefas.

	Else
		ApMsgAlert( "Não foi encontrado nenhuma nota fiscal com os parametros informados!!" )
	EndIf

	//(cAliasSQL)->(DbCloseArea())

Return()



/*---------------------------------------------------------------------------------------
{Protheus.doc} MenuDef
Responsavel montar campos nas colunas com sas respectivas caracteristica
@author     DAC - Denilso Almeida Carvalho
@single		29/04/2020
@version    P.12
@obs        
@project    
@menu       Nao Informado
@history    
---------------------------------------------------------------------------------------*/
Static Function MontaColunas(_cCampo, _cTitulo, _nArrData, _cPicture, _nAlign, _nSize, _nDecimal, _cTipo, _cCombo,_lEdita)
Local _aColumn
Local _bData 	    := {||}
Local _aCombo       := {}
Local _cVar         := Nil
Local _bFunction    := &("{||.T.}")
Default _nAlign 	:= 1
Default _nSize 	    := 20
Default _nDecimal   := 0
Default _nArrData   := 0
Default _cTipo      := ""
Default _cCombo     := ""
Default _lEdita     := .F.
Begin Sequence	
	If _nArrData > 0
		_bData := &("{||" + _cCampo +"}") //&("{||_oBrowse:DataArray[_oBrowse:At(),"+STR(nArrData)+"]}")
        //Caso seja para editar mocar campo memoria
        If _lEdita
            _cVar := "M->"+_cCampo
            _bFunction :=    &("{||DblClickBrow("+Str(_nArrData)+")}")  //{|| DblClickBrow()}
        Endif
    Endif
	/* Array da coluna
	[n][01] Título da coluna
	[n][02] Code-Block de carga dos dados
	[n][03] Tipo de dados
	[n][04] Máscara
	[n][05] Alinhamento (0=Centralizado, 1=Esquerda ou 2=Direita)
	[n][06] Tamanho
	[n][07] Decimal
	[n][08] Indica se permite a edição
	[n][09] Code-Block de validação da coluna após a edição
	[n][10] Indica se exibe imagem
	[n][11] Code-Block de execução do duplo clique
	[n][12] Variável a ser utilizada na edição (ReadVar)
	[n][13] Code-Block de execução do clique no header
	[n][14] Indica se a coluna está deletada
	[n][15] Indica se a coluna será exibida nos detalhes do Browse
	[n][16] Opções de carga dos dados (Ex: 1=Sim, 2=Não)
	*/
    //Caso o campo tenha opções de combo informar
    If !Empty(_cCombo)
        _aCombo     := StrTokArr(_cCombo, ';')
    Endif    
	_aColumn := {   _cTitulo,   ;   //01 
                    _bData,     ;   //02
                    _cTipo,     ;   //03
                    _cPicture,  ;   //04
                    _nAlign,    ;   //05
                    _nSize,     ;   //06
                    _nDecimal,  ;   //07
                    _lEdita,    ;   //08
                    {||.T.},    ;   //09
                    .F.,        ;   //10
                    _bFunction,    ;   //11
                    _cCampo,      ;   //12
                    {||.T.},    ;   //13
                    .F.,        ;   //14
                    .F.,        ;   //15
                    _aCombo}        //16
End Sequence
Return {_aColumn}
