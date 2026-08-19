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
Local   _aBrwFil    := {}
Local   _aStru      := {}  //Estrutura do Banco
Local   _aRetper    := {}
Local   _nPos       := 0
Local   nStatus     := 0
Local   cFilialEmp  := "          "
Local   cFilialSD2  := "2010022001"
Local   cFilialSE1  := "201002    "
Local   cFilialVX5  := "201002    "
Local   cFilialVRL  := "2010      "
Local   cCgcPrefix  := "2940262200"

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
Private aParamBox   := {}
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
Private _dDtIni     := ""
Private _dDtFim     := ""
Private _cRot       := "ZFATF028" 

Static cMark  := GetMark()

    //Usuario = solicitante, cadastrado na tabela - DbSeek( xFilial("SZX") + cUser + UPPER(Alltrim(cRotina)) ), para não acessar
    //IF U_ZGENUSER( RetCodUsr() ,"ZFATF028" ,.T.) = .F. 
   	//   RETURN Nil
	//ENDIF

    aAdd(aParamBox,{ 1, "Emissão de  " , Date(), "D", "", "","", 50,.F.})
    aAdd(aParamBox,{ 1, "Emissão até " , Date(), "D", "", "","", 50,.F.})
       
    //Criar a tabela temporária
    //AAdd(aCampos,{"VRK" , "VRK_PEDIDO" , .T.})
    //AAdd(aCampos,{"SC5" , "C5_XTIPVEN" , .T.}) 
 	
    aAdd(aCampos,{"MARK", "D2_XMARKFP", "C", 01, 0, "@!" , .F. /*não ncluir no browse*/})
    AAdd(aCampos,{"SE1" , "E1_FILIAL"  , .T.})
    AAdd(aCampos,{"SD2" , "D2_PEDIDO"  , .T.})
    AAdd(aCampos,{"VRJ" , "VRJ_FORPAG" , .T.})
    AAdd(aCampos,{"VV3" , "VV3_DESCRI" , .T.})
    AAdd(aCampos,{"VRK" , "VRK_CHASSI" , .T.}) 
    AAdd(aCampos,{"VV1" , "VV1_CODMAR" , .T.})
    AAdd(aCampos,{"VX5" , "VX5_DESCRI" , .T.})
    //AAdd(aCampos,{"COREXT" , "VX5_DESCRI" , "C", 10, 0, "@!",.T. })
    //AAdd(aCampos,{"VX5" , "COREXT"     , .T.})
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
    AAdd(aCampos,{"SE4" , "E4_DESCRI"  , .T.})
    AAdd(aCampos,{"SD1" , "D1_NFORI"   , .T.})
    AAdd(aCampos,{"SD1" , "D1_DOC"     , .T.})
    AAdd(aCampos,{"SD1" , "D1_SERIE"   , .T.})
    AAdd(aCampos,{"SD1" , "D1_EMISSAO" , .T.}) 
    AAdd(aCampos,{"VRL" , "VRL_XFORPA" , .T.})  
    //AAdd(aCampos,{"SD2" , "D2REGIS"    , .T.})    
    //AAdd(aCampos,{"SD2" , "D2_NUMSERI" , .T.})
    //AAdd(aCampos,{"TR_EMISPED"     ,"D",008,0,,})       
    //AAdd(aCampos,{"SD2" , "D2_PEDIDO"  , .T.})
    //AAdd(aCampos,{"VV2" , "VV2_OPCION" , .T.})
    //AAdd(aCampos,{"VX5" , "VX5_DESCRI" , .T.})
    //AAdd(aCampos,{"TR_DESCTES"     ,"C",040,0, "@!" , .T.}) 
 	//aAdd(aCampos,{""    , "RECNOSD2"   , "N","Recno SD2"  , 10, 0, /*PICTURE*/,.F. /*não ncluir no browse*/})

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

        ElseIF  Len(aCampos[_nPos]) == 7
            If aCampos[_nPos,Len(aCampos[_nPos])]  //Valida se a coluna irá para o Browse
                Aadd(_aBrwFil,{ aCampos[_nPos,1],;             //titulo
                                aCampos[_nPos,2],;             //campo
                                aCampos[_nPos,3],;             //tipo
                                aCampos[_nPos,4],;             //tamanho  /  
                                aCampos[_nPos,5],;             //decimal
                                aCampos[_nPos,6];              //pict
                                })
            Endif
            Aadd(_aStru, { aCampos[_nPos,02], aCampos[_nPos,03], aCampos[_nPos,04], aCampos[_nPos,05] })

        Else

            MsgInfo("Erro na estrutura linha: " + Str(_nPos))      
     
        Endif
    Next

    If !ParamBox(aParamBox, "Parâmetros", @_aRetPer )
        Return Nil
    EndIf
    _dDtIni := Dtos(MV_par01)
    _dDtFim := Dtos(MV_par02)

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

    _cQuery := " INSERT INTO "+_cTable+"                                                                                    "+(Chr(13)+Chr(10))
    _cQuery += " ("
    For _nPos := 01 To Len(_aStru)
        _cQuery += _aStru[_nPos,1]
        _cQuery += ", "
    NEXT _nPos
    _cQuery += "D2REGIS " 
    _cQuery += " )"+ CRLF
   
   /* _cQuery += "SELECT  " + CRLF
    //montar os campos que possuem no dicionário os demais que não estão no dicionário devem ser os ultimos e implemeentados conforme select
    _lInicio:= .T.
    For _nPos := 1 To Len(aCampos)   
        If Len(aCampos[_nPos]) == 3
            If !_lInicio
 	            _cQuery +=  "   ,"+aCampos[_nPos,1] +"." +aCampos[_nPos,2]+ " AS "+ aCampos[_nPos,2] +CRLF
            Else
 	            _cQuery +=  "    "+aCampos[_nPos,1] +"." +aCampos[_nPos,2]+ " AS "+ aCampos[_nPos,2] +CRLF
                _lInicio:= .F.
            Endif
        Endif 
    Next _nPos
*/
    
  	_cQuery += " WITH CTE_SE1 AS ( " + CRLF
    _cQuery += "     SELECT /*+ MATERIALIZE */ " + CRLF
    _cQuery += "         E1_FILIAL, E1_NUM, E1_PREFIXO, E1_CLIENTE, E1_LOJA, " + CRLF
    _cQuery += "         E1_EMISSAO, E1_VENCTO, E1_BAIXA, E1_VALOR, E1_PARCELA, E1_SALDO " + CRLF
    _cQuery += "     FROM " + RetSqlName("SE1") + " SE1 "      + CRLF
    _cQuery += "     WHERE E1_FILIAL = '" + cFilialSE1 + "' "  + CRLF
    _cQuery += "	      AND SE1.E1_EMISSAO BETWEEN '" + _dDtIni + "' AND '" + _dDtFim + "' " + CRLF
    _cQuery += "       AND E1_BAIXA <> ' ' "  + CRLF
    _cQuery += "       AND D_E_L_E_T_ = ' ' " + CRLF
    _cQuery += " ), " + CRLF
    _cQuery += " CTE_SA1 AS ( " + CRLF
    _cQuery += "     SELECT /*+ MATERIALIZE */ " + CRLF
    _cQuery += "         A1_FILIAL, A1_COD, A1_LOJA, A1_CGC, A1_NOME, A1_MUN, A1_EST, A1_NREDUZ " + CRLF
    _cQuery += "     FROM " + RetSqlName("SA1") + " SA1 "       + CRLF
    _cQuery += "     WHERE A1_FILIAL = '" + cFilialEmp + "' "   + CRLF
    _cQuery += "       AND A1_CGC LIKE '" + cCgcPrefix + "%' "  + CRLF
    _cQuery += "       AND D_E_L_E_T_ = ' ' "                   + CRLF
    _cQuery += " ), " + CRLF
    _cQuery += " CTE_BASE AS ( " + CRLF
    _cQuery += "     SELECT /*+ MATERIALIZE */ " + CRLF
    _cQuery += "         SD2.D2_FILIAL, "             + CRLF
    _cQuery += "         SD2.R_E_C_N_O_ AS D2REGIS, " + CRLF
    _cQuery += "         SD2.D2_PEDIDO, "             + CRLF
    _cQuery += "         SD2.D2_NUMSERI, "            + CRLF
    _cQuery += "         SD2.D2_DOC, "                + CRLF
    _cQuery += "         SD2.D2_SERIE, "              + CRLF
    _cQuery += "         SD2.D2_CLIENTE, "            + CRLF
    _cQuery += "         SD2.D2_LOJA, "               + CRLF
    _cQuery += "         SD2.D2_ITEMPV, "             + CRLF
    _cQuery += "         SD2.D2_COD, "                + CRLF
    _cQuery += "         SD2.D2_XDTEMA, "             + CRLF
    _cQuery += "         E1.E1_EMISSAO, "             + CRLF
    _cQuery += "         E1.E1_VENCTO, "              + CRLF
    _cQuery += "         E1.E1_BAIXA, "               + CRLF
    _cQuery += "         E1.E1_VALOR, "               + CRLF
    _cQuery += "         E1.E1_PARCELA, "             + CRLF
    _cQuery += "         E1.E1_SALDO, "               + CRLF
    _cQuery += "         SA1.A1_CGC, "                + CRLF
    _cQuery += "         SA1.A1_NOME, "               + CRLF
    _cQuery += "         SA1.A1_MUN, "                + CRLF
    _cQuery += "         SA1.A1_EST, "                + CRLF
    _cQuery += "         SA1.A1_NREDUZ "              + CRLF
    _cQuery += "     FROM " + RetSqlName("SD2") + " SD2 "    + CRLF
    _cQuery += "     JOIN CTE_SE1 E1 "                       + CRLF
    _cQuery += "         ON E1.E1_NUM = SD2.D2_DOC "         + CRLF
    _cQuery += "        AND E1.E1_PREFIXO = SD2.D2_SERIE "   + CRLF
    _cQuery += "        AND E1.E1_CLIENTE = SD2.D2_CLIENTE " + CRLF
    _cQuery += "        AND E1.E1_LOJA = SD2.D2_LOJA "       + CRLF
    _cQuery += "     JOIN CTE_SA1 SA1 " + CRLF
    _cQuery += "         ON SA1.A1_COD = SD2.D2_CLIENTE "    + CRLF
    _cQuery += "        AND SA1.A1_LOJA = SD2.D2_LOJA "      + CRLF
    _cQuery += "     WHERE SD2.D2_FILIAL = '" + cFilialSD2 + "' " + CRLF
    _cQuery += "       AND SD2.D2_DOC <> ' ' "               + CRLF
    _cQuery += "       AND SD2.D2_NUMSERI <> ' ' "           + CRLF
    _cQuery += "       AND SD2.D2_XDTEMA = ' '  "            + CRLF
    _cQuery += "       AND SD2.D_E_L_E_T_ = ' ' "            + CRLF
    _cQuery += " ) " + CRLF
    _cQuery += " SELECT DISTINCT " + CRLF
    _cQuery += "     ' ' AS D2_XMARKFP, "                    + CRLF
    _cQuery += "     SD2.D2_FILIAL AS E1_FILIAL, "           + CRLF
    _cQuery += "     SD2.D2_PEDIDO, "                        + CRLF
    _cQuery += "     SF2.F2_COND AS VRJ_FORPAG, "            + CRLF
    _cQuery += "     COALESCE(VV3.VV3_DESCRI, '  ') AS VV3_DESCRI, " + CRLF
    _cQuery += "     SD2.D2_NUMSERI AS VRK_CHASSI, "         + CRLF
    _cQuery += "     COALESCE(VV1.VV1_CODMAR, SC6.C6_XCODMAR) AS VV1_CODMAR, " + CRLF
    _cQuery += "     COALESCE(VX5.VX5_DESCRI, ' ') AS VX5_DESCRI, " + CRLF
    //_cQuery += "     COALESCE(VX5B.VX5_DESCRI, ' ') AS COREXT, "    + CRLF
    _cQuery += "     COALESCE(VRK.VRK_MODVEI, VV1.VV1_MODVEI, ' ') AS VRK_MODVEI, " + CRLF
    _cQuery += "     SC6.C6_XMODVEI, "                       + CRLF
    _cQuery += "     COALESCE(VRK.VRK_FABMOD, VV1.VV1_FABMOD, ' ') AS VRK_FABMOD, " + CRLF
    _cQuery += "     SC6.C6_XFABMOD, "                       + CRLF
    _cQuery += "     COALESCE(VV2.VV2_OPCION, ' ') AS VV2_OPCION, " + CRLF
    _cQuery += "     SD2.D2_COD, "                           + CRLF
    _cQuery += "     SD2.D2_XDTEMA, "                        + CRLF
    _cQuery += "     SF2.F2_DOC AS VV0_NUMNFI, "             + CRLF
    _cQuery += "     SF2.F2_SERIE AS VV0_SERNFI, "           + CRLF
    _cQuery += "     SF2.F2_EMISSAO AS VV0_DATEMI, "         + CRLF
    _cQuery += "     COALESCE(VRK.VRK_VALTAB, SC6.C6_XPRCTAB) AS VRK_VALTAB, " + CRLF
    _cQuery += "     SF2.F2_VALFAT, "                        + CRLF
    _cQuery += "     SF2.F2_CHVNFE, "                        + CRLF
    _cQuery += "     COALESCE(SD2.E1_EMISSAO, ' ') AS E1_EMISSAO, " + CRLF
    _cQuery += "     COALESCE(SD2.E1_VENCTO, ' ') AS E1_VENCTO, "   + CRLF
    _cQuery += "     COALESCE(SD2.E1_BAIXA, ' ') AS E1_BAIXA, "     + CRLF
    _cQuery += "     COALESCE(SD2.E1_VALOR, 0) AS E1_VALOR, "       + CRLF
    _cQuery += "     COALESCE(SD2.E1_PARCELA, ' ') AS E1_PARCELA, " + CRLF
    _cQuery += "     COALESCE(SD2.E1_SALDO, 0) AS E1_SALDO, "       + CRLF
    _cQuery += "     SD2.A1_CGC, "                                  + CRLF
    _cQuery += "     SD2.A1_NOME, "                                 + CRLF
    _cQuery += "     SD2.A1_MUN, "                                  + CRLF
    _cQuery += "     SD2.A1_EST, "                                  + CRLF
    _cQuery += "     SD2.A1_NREDUZ, "                               + CRLF
    _cQuery += "     SE4.E4_DESCRI, "                               + CRLF
    _cQuery += "     COALESCE(SD1.D1_NFORI, '         ') AS D1_NFORI, " + CRLF
    _cQuery += "     COALESCE(SD1.D1_DOC, '         ') AS D1_DOC, " + CRLF
    _cQuery += "     COALESCE(SD1.D1_SERIE, '   ') AS D1_SERIE, "   + CRLF
    _cQuery += "     COALESCE(SD1.D1_EMISSAO, '      ') AS D1_EMISSAO, " + CRLF
    _cQuery += "     COALESCE(VRL.VRL_XFORPA, '  ') AS VRL_XFORPA,"+ CRLF
    _cQuery += "     D2REGIS "                                     + CRLF 
    _cQuery += " FROM CTE_BASE SD2 "                                + CRLF
    _cQuery += " JOIN " + RetSqlName("SF2") + " SF2 "               + CRLF
    _cQuery += "     ON SF2.F2_FILIAL = '" + cFilialSD2 + "' "      + CRLF
    _cQuery += "    AND SF2.F2_DOC = SD2.D2_DOC "                   + CRLF
    _cQuery += "    AND SF2.F2_SERIE = SD2.D2_SERIE "               + CRLF
    _cQuery += "    AND SF2.F2_CLIENTE = SD2.D2_CLIENTE "           + CRLF
    _cQuery += "    AND SF2.F2_LOJA = SD2.D2_LOJA "                 + CRLF
    _cQuery += "    AND SF2.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " JOIN " + RetSqlName("SC6") + " SC6 "               + CRLF
    _cQuery += "     ON SC6.C6_FILIAL = '" + cFilialSD2 + "' "      + CRLF
    _cQuery += "    AND SC6.C6_NUM = SD2.D2_PEDIDO "                + CRLF
    _cQuery += "    AND SC6.C6_ITEM = SD2.D2_ITEMPV "               + CRLF
    _cQuery += "    AND SC6.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " JOIN " + RetSqlName("SC5") + " SC5 "               + CRLF
    _cQuery += "     ON SC5.C5_FILIAL = '" + cFilialSD2 + "' "      + CRLF
    _cQuery += "    AND SC5.C5_NUM = SC6.C6_NUM "                   + CRLF
    _cQuery += "    AND SC5.C5_XTIPVEN = '01' "                     + CRLF
    _cQuery += "    AND SC5.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " JOIN " + RetSqlName("SE4") + " SE4 "               + CRLF
    _cQuery += "     ON SE4.E4_FILIAL = '" + cFilialEmp + "' "      + CRLF
    _cQuery += "    AND SE4.E4_CODIGO = SF2.F2_COND "               + CRLF
    _cQuery += "    AND SE4.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("VV0") + " VV0 "          + CRLF
    _cQuery += "     ON VV0.VV0_FILIAL = '" + cFilialSD2 + "' "     + CRLF
    _cQuery += "    AND VV0.VV0_CODCLI = SD2.D2_CLIENTE "           + CRLF
    _cQuery += "    AND VV0.VV0_LOJA = SD2.D2_LOJA "                + CRLF
    _cQuery += "    AND VV0.VV0_SERNFI = SD2.D2_SERIE "             + CRLF
    _cQuery += "    AND VV0.VV0_NUMNFI = SD2.D2_DOC "               + CRLF
    _cQuery += "    AND VV0.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("VV1") + " VV1 "          + CRLF
    _cQuery += "     ON VV1.VV1_FILIAL = '" + cFilialEmp + "' "     + CRLF
    _cQuery += "    AND VV1.VV1_CHASSI = SD2.D2_NUMSERI "           + CRLF
    _cQuery += "    AND VV1.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("VV2") + " VV2 "          + CRLF
    _cQuery += "     ON VV2.VV2_FILIAL = '" + cFilialEmp + "' "     + CRLF
    _cQuery += "    AND VV2.VV2_CODMAR = VV1.VV1_CODMAR "           + CRLF
    _cQuery += "    AND VV2.VV2_MODVEI = VV1.VV1_MODVEI "           + CRLF
    _cQuery += "    AND VV2.VV2_SEGMOD = VV1.VV1_SEGMOD "           + CRLF
    _cQuery += "    AND VV2.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("VRK") + " VRK "          + CRLF
    _cQuery += "     ON VRK.VRK_FILIAL = '" + cFilialSD2 + "' "     + CRLF
    _cQuery += "    AND VRK.VRK_NUMTRA = VV0.VV0_NUMTRA "           + CRLF
    _cQuery += "    AND VRK.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("VRJ") + " VRJ "          + CRLF
    _cQuery += "     ON VRJ.VRJ_FILIAL = VRK.VRK_FILIAL "           + CRLF
    _cQuery += "    AND VRJ.VRJ_PEDIDO = VRK.VRK_PEDIDO "           + CRLF
    _cQuery += "    AND VRJ.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " JOIN " + RetSqlName("VV3") + " VV3 "               + CRLF
    _cQuery += "     ON VV3.VV3_FILIAL = '" + cFilialSD2 + "' "     + CRLF
    _cQuery += "    AND VV3.VV3_TIPVEN = COALESCE(VRJ.VRJ_TIPVEN, SC5.C5_XTIPVEN) " + CRLF
    _cQuery += "    AND VV3.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("SD1") + " SD1 "          + CRLF
    _cQuery += "     ON SD1.D1_FILIAL = '" + cFilialSD2 + "' "      + CRLF
    _cQuery += "    AND SD1.D1_TIPO = 'D' "                         + CRLF
    _cQuery += "    AND SD1.D1_NFORI = SF2.F2_DOC "                 + CRLF
    _cQuery += "    AND SD1.D1_SERIORI = SF2.F2_SERIE "             + CRLF
    _cQuery += "    AND SD1.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("VX5") + " VX5 "          + CRLF
    _cQuery += "     ON VX5.VX5_FILIAL = '" + cFilialVX5 + "' "     + CRLF
    _cQuery += "    AND VX5.VX5_CHAVE = '068' "                     + CRLF
    _cQuery += "    AND VX5.VX5_CODIGO = VV2.VV2_OPCION "           + CRLF
    _cQuery += "    AND VX5.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("VX5") + " VX5B "         + CRLF
    _cQuery += "     ON VX5B.VX5_FILIAL = '" + cFilialVX5 + "' "    + CRLF
    _cQuery += "    AND VX5B.VX5_CHAVE = '067' "                    + CRLF
    _cQuery += "    AND VX5B.VX5_CODIGO = VV2.VV2_COREXT "          + CRLF
    _cQuery += "    AND VX5B.D_E_L_E_T_ = ' ' "                     + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("VRL") + " VRL "          + CRLF
    _cQuery += "     ON VRL.VRL_FILIAL = '" + cFilialVRL + "' "     + CRLF
    _cQuery += "    AND VRL.VRL_PEDIDO = VRK.VRK_PEDIDO "           + CRLF
    _cQuery += "    AND VRL.VRL_ITEPED = VRK.VRK_ITEPED "           + CRLF
    _cQuery += "    AND VRL.VRL_E1NUM = VRK.VRK_PEDIDO "            + CRLF
    _cQuery += "    AND VRL.VRL_E1PARC = SD2.E1_PARCELA "           + CRLF
    _cQuery += "    AND VRL.VRL_E1PREF = 'PVM' "                    + CRLF
    _cQuery += "    AND VRL.D_E_L_E_T_ = ' ' "                      + CRLF
    _cQuery += " LEFT JOIN " + RetSqlName("SE4") + " SE4B "         + CRLF
    _cQuery += "     ON SE4B.E4_FILIAL = '" + cFilialEmp + "' "     + CRLF
    _cQuery += "    AND SE4B.E4_CODIGO = VRL.VRL_XFORPA "           + CRLF
    _cQuery += "    AND SE4B.D_E_L_E_T_ = ' ' "                     + CRLF
  
    //_cQuery += " ORDER BY 7 "                                       + CRLF
    //1,2, 11,12 ,25

   // _cQuery += "     SD2.D2REGIS, "                                 + CRLF
   // _cQuery += "     ' ' AS D_E_L_E_T_ "                            + CRLF
   //_cQuery += "     COALESCE(VRK.VRK_PEDIDO, '   ') AS VRK_PEDIDO, " + CRLF
   //_cQuery += "     SC5.C5_XTIPVEN, "                       + CRLF
  
    nStatus := TCSqlExec(_cQuery)

    If (nStatus < 0)
        MsgStop("TCSQLError() " + TCSQLError(), "Registros ")
        Break    
    Endif
    
    (cAliasSQL)->(DbGoTop())
	If (cAliasSQL)->(Eof())
		MSGINFO( "Não existe dados para esta solicitação", "Atenção" )
		Break
	Endif

    DbSelectArea(cAliasSQL)

    If !(cAliasSQL)->(Eof())
            //aAdd(aSeek,{"NF"	        ,{{ ""    ,"C"    ,009    ,000    ,"NOTA"    ,"@!"   }} } )
            oBrowse:= FWMarkBrowse():New()
            oBrowse:SetFieldMark( 'D2_XMARKFP' ) //Indica o campo que deverá ser atualizado com a marca no registro
	        oBrowse:SetMark( cMark , "SD2", "D2_XMARKFP") //cMark, cAlias, cField 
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
    
Return Nil  


/*
=====================================================================================
Programa.:              Popular_Temporaria
Autor....:              A. Oliveira
Data.....:              03/06/2026
Descricao / Objetivo:   Função para Popular tabela Temporaria
Doc. Origem:                  
Solicitante:            Faturamento
Uso......:              U_ZFATF028
Obs......:
=====================================================================================
*/
Static Function Popular_Temporaria()
Local cFilialEmp := "          "
Local cFilialSD2 := "2010022001"
Local cFilialSE1 := "201002    "
Local cFilialVX5 := "201002    "
Local cFilialVRL := "2010      "
Local cCgcPrefix := "2940262200"

    _dDtIni := Dtos(MV_par01)
    _dDtFim := Dtos(MV_par02)
    
    IncProc("Efetuando a geracao dos dados.") 

    If Select( (cAliasSQL) ) > 0
       (cAliasSQL)->(DbCloseArea())
    EndIf

	cQuery := " WITH CTE_SE1 AS ( " + CRLF
    cQuery += "     SELECT /*+ MATERIALIZE */ " + CRLF
    cQuery += "         E1_FILIAL, E1_NUM, E1_PREFIXO, E1_CLIENTE, E1_LOJA, " + CRLF
    cQuery += "         E1_EMISSAO, E1_VENCTO, E1_BAIXA, E1_VALOR, E1_PARCELA, E1_SALDO " + CRLF
    cQuery += "     FROM " + RetSqlName("SE1") + " SE1 "      + CRLF
    cQuery += "     WHERE E1_FILIAL = '" + cFilialSE1 + "' "  + CRLF
    cQuery += "	      AND SE1.E1_EMISSAO BETWEEN '" + _dDtIni + "' AND '" + _dDtFim + "' " + CRLF
    cQuery += "       AND E1_BAIXA <> ' ' "  + CRLF
    cQuery += "       AND D_E_L_E_T_ = ' ' " + CRLF
    cQuery += " ), " + CRLF
    cQuery += " CTE_SA1 AS ( " + CRLF
    cQuery += "     SELECT /*+ MATERIALIZE */ " + CRLF
    cQuery += "         A1_FILIAL, A1_COD, A1_LOJA, A1_CGC, A1_NOME, A1_MUN, A1_EST, A1_NREDUZ " + CRLF
    cQuery += "     FROM " + RetSqlName("SA1") + " SA1 "       + CRLF
    cQuery += "     WHERE A1_FILIAL = '" + cFilialEmp + "' "   + CRLF
    cQuery += "       AND A1_CGC LIKE '" + cCgcPrefix + "%' "  + CRLF
    cQuery += "       AND D_E_L_E_T_ = ' ' "                   + CRLF
    cQuery += " ), " + CRLF
    cQuery += " CTE_BASE AS ( " + CRLF
    cQuery += "     SELECT /*+ MATERIALIZE */ " + CRLF
    cQuery += "         SD2.D2_FILIAL, "             + CRLF
    cQuery += "         SD2.R_E_C_N_O_ AS D2REGIS, " + CRLF
    cQuery += "         SD2.D2_PEDIDO, "             + CRLF
    cQuery += "         SD2.D2_NUMSERI, "            + CRLF
    cQuery += "         SD2.D2_DOC, "                + CRLF
    cQuery += "         SD2.D2_SERIE, "              + CRLF
    cQuery += "         SD2.D2_CLIENTE, "            + CRLF
    cQuery += "         SD2.D2_LOJA, "               + CRLF
    cQuery += "         SD2.D2_ITEMPV, "             + CRLF
    cQuery += "         SD2.D2_COD, "                + CRLF
    cQuery += "         SD2.D2_XDTEMA, "             + CRLF
    cQuery += "         E1.E1_EMISSAO, "             + CRLF
    cQuery += "         E1.E1_VENCTO, "              + CRLF
    cQuery += "         E1.E1_BAIXA, "               + CRLF
    cQuery += "         E1.E1_VALOR, "               + CRLF
    cQuery += "         E1.E1_PARCELA, "             + CRLF
    cQuery += "         E1.E1_SALDO, "               + CRLF
    cQuery += "         SA1.A1_CGC, "                + CRLF
    cQuery += "         SA1.A1_NOME, "               + CRLF
    cQuery += "         SA1.A1_MUN, "                + CRLF
    cQuery += "         SA1.A1_EST, "                + CRLF
    cQuery += "         SA1.A1_NREDUZ "              + CRLF
    cQuery += "     FROM " + RetSqlName("SD2") + " SD2 "    + CRLF
    cQuery += "     JOIN CTE_SE1 E1 "                       + CRLF
    cQuery += "         ON E1.E1_NUM = SD2.D2_DOC "         + CRLF
    cQuery += "        AND E1.E1_PREFIXO = SD2.D2_SERIE "   + CRLF
    cQuery += "        AND E1.E1_CLIENTE = SD2.D2_CLIENTE " + CRLF
    cQuery += "        AND E1.E1_LOJA = SD2.D2_LOJA "       + CRLF
    cQuery += "     JOIN CTE_SA1 SA1 " + CRLF
    cQuery += "         ON SA1.A1_COD = SD2.D2_CLIENTE "    + CRLF
    cQuery += "        AND SA1.A1_LOJA = SD2.D2_LOJA "      + CRLF
    cQuery += "     WHERE SD2.D2_FILIAL = '" + cFilialSD2 + "' " + CRLF
    cQuery += "       AND SD2.D2_DOC <> ' ' "               + CRLF
    cQuery += "       AND SD2.D2_NUMSERI <> ' ' "           + CRLF
    cQuery += "       AND SD2.D2_XDTEMA = ' '  "            + CRLF
    cQuery += "       AND SD2.D_E_L_E_T_ = ' ' "            + CRLF
    cQuery += " ) " + CRLF
    cQuery += " SELECT DISTINCT " + CRLF
    cQuery += "     ' ' AS D2_XMARKFP, "                    + CRLF
    cQuery += "     SD2.D2_FILIAL AS E1_FILIAL, "           + CRLF
    cQuery += "     SD2.D2_PEDIDO, "                        + CRLF
    cQuery += "     SF2.F2_COND AS VRJ_FORPAG, "            + CRLF
    cQuery += "     COALESCE(VV3.VV3_DESCRI, '  ') AS VV3_DESCRI, " + CRLF
    cQuery += "     SD2.D2_NUMSERI AS VRK_CHASSI, "         + CRLF
    cQuery += "     COALESCE(VV1.VV1_CODMAR, SC6.C6_XCODMAR) AS VV1_CODMAR, " + CRLF
    cQuery += "     COALESCE(VX5.VX5_DESCRI, ' ') AS VX5_DESCRI, " + CRLF
    //cQuery += "     COALESCE(VX5B.VX5_DESCRI, ' ') AS COREXT, "    + CRLF
    cQuery += "     COALESCE(VRK.VRK_MODVEI, VV1.VV1_MODVEI, ' ') AS VRK_MODVEI, " + CRLF
    cQuery += "     SC6.C6_XMODVEI, "                       + CRLF
    cQuery += "     COALESCE(VRK.VRK_FABMOD, VV1.VV1_FABMOD, ' ') AS VRK_FABMOD, " + CRLF
    cQuery += "     SC6.C6_XFABMOD, "                       + CRLF
    cQuery += "     COALESCE(VV2.VV2_OPCION, ' ') AS VV2_OPCION, " + CRLF
    cQuery += "     SD2.D2_COD, "                           + CRLF
    cQuery += "     SD2.D2_XDTEMA, "                        + CRLF
    cQuery += "     SF2.F2_DOC AS VV0_NUMNFI, "             + CRLF
    cQuery += "     SF2.F2_SERIE AS VV0_SERNFI, "           + CRLF
    cQuery += "     SF2.F2_EMISSAO AS VV0_DATEMI, "         + CRLF
    cQuery += "     COALESCE(VRK.VRK_VALTAB, SC6.C6_XPRCTAB) AS VRK_VALTAB, " + CRLF
    cQuery += "     SF2.F2_VALFAT, "                        + CRLF
    cQuery += "     SF2.F2_CHVNFE, "                        + CRLF
    cQuery += "     COALESCE(SD2.E1_EMISSAO, ' ') AS E1_EMISSAO, " + CRLF
    cQuery += "     COALESCE(SD2.E1_VENCTO, ' ') AS E1_VENCTO, "   + CRLF
    cQuery += "     COALESCE(SD2.E1_BAIXA, ' ') AS E1_BAIXA, "     + CRLF
    cQuery += "     COALESCE(SD2.E1_VALOR, 0) AS E1_VALOR, "       + CRLF
    cQuery += "     COALESCE(SD2.E1_PARCELA, ' ') AS E1_PARCELA, " + CRLF
    cQuery += "     COALESCE(SD2.E1_SALDO, 0) AS E1_SALDO, "       + CRLF
    cQuery += "     SD2.A1_CGC, "                                  + CRLF
    cQuery += "     SD2.A1_NOME, "                                 + CRLF
    cQuery += "     SD2.A1_MUN, "                                  + CRLF
    cQuery += "     SD2.A1_EST, "                                  + CRLF
    cQuery += "     SD2.A1_NREDUZ, "                               + CRLF
    cQuery += "     SE4.E4_DESCRI, "                               + CRLF
    cQuery += "     COALESCE(SD1.D1_NFORI, '         ') AS D1_NFORI, " + CRLF
    cQuery += "     COALESCE(SD1.D1_DOC, '         ') AS D1_DOC, " + CRLF
    cQuery += "     COALESCE(SD1.D1_SERIE, '   ') AS D1_SERIE, "   + CRLF
    cQuery += "     COALESCE(SD1.D1_EMISSAO, '      ') AS D1_EMISSAO, " + CRLF
    cQuery += "     COALESCE(VRL.VRL_XFORPA, '  ') AS VRL_XFORPA "+ CRLF
    //cQuery += "     SD2.R_E_C_N_O_ AS D2REGIS "                   + CRLF 
    cQuery += " FROM CTE_BASE SD2 "                                + CRLF
    cQuery += " JOIN " + RetSqlName("SF2") + " SF2 "               + CRLF
    cQuery += "     ON SF2.F2_FILIAL = '" + cFilialSD2 + "' "      + CRLF
    cQuery += "    AND SF2.F2_DOC = SD2.D2_DOC "                   + CRLF
    cQuery += "    AND SF2.F2_SERIE = SD2.D2_SERIE "               + CRLF
    cQuery += "    AND SF2.F2_CLIENTE = SD2.D2_CLIENTE "           + CRLF
    cQuery += "    AND SF2.F2_LOJA = SD2.D2_LOJA "                 + CRLF
    cQuery += "    AND SF2.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " JOIN " + RetSqlName("SC6") + " SC6 "               + CRLF
    cQuery += "     ON SC6.C6_FILIAL = '" + cFilialSD2 + "' "      + CRLF
    cQuery += "    AND SC6.C6_NUM = SD2.D2_PEDIDO "                + CRLF
    cQuery += "    AND SC6.C6_ITEM = SD2.D2_ITEMPV "               + CRLF
    cQuery += "    AND SC6.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " JOIN " + RetSqlName("SC5") + " SC5 "               + CRLF
    cQuery += "     ON SC5.C5_FILIAL = '" + cFilialSD2 + "' "      + CRLF
    cQuery += "    AND SC5.C5_NUM = SC6.C6_NUM "                   + CRLF
    cQuery += "    AND SC5.C5_XTIPVEN = '01' "                     + CRLF
    cQuery += "    AND SC5.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " JOIN " + RetSqlName("SE4") + " SE4 "               + CRLF
    cQuery += "     ON SE4.E4_FILIAL = '" + cFilialEmp + "' "      + CRLF
    cQuery += "    AND SE4.E4_CODIGO = SF2.F2_COND "               + CRLF
    cQuery += "    AND SE4.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("VV0") + " VV0 "          + CRLF
    cQuery += "     ON VV0.VV0_FILIAL = '" + cFilialSD2 + "' "     + CRLF
    cQuery += "    AND VV0.VV0_CODCLI = SD2.D2_CLIENTE "           + CRLF
    cQuery += "    AND VV0.VV0_LOJA = SD2.D2_LOJA "                + CRLF
    cQuery += "    AND VV0.VV0_SERNFI = SD2.D2_SERIE "             + CRLF
    cQuery += "    AND VV0.VV0_NUMNFI = SD2.D2_DOC "               + CRLF
    cQuery += "    AND VV0.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("VV1") + " VV1 "          + CRLF
    cQuery += "     ON VV1.VV1_FILIAL = '" + cFilialEmp + "' "     + CRLF
    cQuery += "    AND VV1.VV1_CHASSI = SD2.D2_NUMSERI "           + CRLF
    cQuery += "    AND VV1.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("VV2") + " VV2 "          + CRLF
    cQuery += "     ON VV2.VV2_FILIAL = '" + cFilialEmp + "' "     + CRLF
    cQuery += "    AND VV2.VV2_CODMAR = VV1.VV1_CODMAR "           + CRLF
    cQuery += "    AND VV2.VV2_MODVEI = VV1.VV1_MODVEI "           + CRLF
    cQuery += "    AND VV2.VV2_SEGMOD = VV1.VV1_SEGMOD "           + CRLF
    cQuery += "    AND VV2.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("VRK") + " VRK "          + CRLF
    cQuery += "     ON VRK.VRK_FILIAL = '" + cFilialSD2 + "' "     + CRLF
    cQuery += "    AND VRK.VRK_NUMTRA = VV0.VV0_NUMTRA "           + CRLF
    cQuery += "    AND VRK.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("VRJ") + " VRJ "          + CRLF
    cQuery += "     ON VRJ.VRJ_FILIAL = VRK.VRK_FILIAL "           + CRLF
    cQuery += "    AND VRJ.VRJ_PEDIDO = VRK.VRK_PEDIDO "           + CRLF
    cQuery += "    AND VRJ.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " JOIN " + RetSqlName("VV3") + " VV3 "               + CRLF
    cQuery += "     ON VV3.VV3_FILIAL = '" + cFilialSD2 + "' "     + CRLF
    cQuery += "    AND VV3.VV3_TIPVEN = COALESCE(VRJ.VRJ_TIPVEN, SC5.C5_XTIPVEN) " + CRLF
    cQuery += "    AND VV3.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("SD1") + " SD1 "          + CRLF
    cQuery += "     ON SD1.D1_FILIAL = '" + cFilialSD2 + "' "      + CRLF
    cQuery += "    AND SD1.D1_TIPO = 'D' "                         + CRLF
    cQuery += "    AND SD1.D1_NFORI = SF2.F2_DOC "                 + CRLF
    cQuery += "    AND SD1.D1_SERIORI = SF2.F2_SERIE "             + CRLF
    cQuery += "    AND SD1.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("VX5") + " VX5 "          + CRLF
    cQuery += "     ON VX5.VX5_FILIAL = '" + cFilialVX5 + "' "     + CRLF
    cQuery += "    AND VX5.VX5_CHAVE = '068' "                     + CRLF
    cQuery += "    AND VX5.VX5_CODIGO = VV2.VV2_OPCION "           + CRLF
    cQuery += "    AND VX5.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("VX5") + " VX5B "         + CRLF
    cQuery += "     ON VX5B.VX5_FILIAL = '" + cFilialVX5 + "' "    + CRLF
    cQuery += "    AND VX5B.VX5_CHAVE = '067' "                    + CRLF
    cQuery += "    AND VX5B.VX5_CODIGO = VV2.VV2_COREXT "          + CRLF
    cQuery += "    AND VX5B.D_E_L_E_T_ = ' ' "                     + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("VRL") + " VRL "          + CRLF
    cQuery += "     ON VRL.VRL_FILIAL = '" + cFilialVRL + "' "     + CRLF
    cQuery += "    AND VRL.VRL_PEDIDO = VRK.VRK_PEDIDO "           + CRLF
    cQuery += "    AND VRL.VRL_ITEPED = VRK.VRK_ITEPED "           + CRLF
    cQuery += "    AND VRL.VRL_E1NUM = VRK.VRK_PEDIDO "            + CRLF
    cQuery += "    AND VRL.VRL_E1PARC = SD2.E1_PARCELA "           + CRLF
    cQuery += "    AND VRL.VRL_E1PREF = 'PVM' "                    + CRLF
    cQuery += "    AND VRL.D_E_L_E_T_ = ' ' "                      + CRLF
    cQuery += " LEFT JOIN " + RetSqlName("SE4") + " SE4B "         + CRLF
    cQuery += "     ON SE4B.E4_FILIAL = '" + cFilialEmp + "' "     + CRLF
    cQuery += "    AND SE4B.E4_CODIGO = VRL.VRL_XFORPA "           + CRLF
    cQuery += "    AND SE4B.D_E_L_E_T_ = ' ' "                     + CRLF
    //cQuery += " ORDER BY 7 "                                       + CRLF
    //1,2, 11,12 ,25

   // cQuery += "     SD2.D2REGIS, "                                 + CRLF
   // cQuery += "     ' ' AS D_E_L_E_T_ "                            + CRLF
   //cQuery += "     COALESCE(VRK.VRK_PEDIDO, '   ') AS VRK_PEDIDO, " + CRLF
   //cQuery += "     SC5.C5_XTIPVEN, "                       + CRLF
  
Return() 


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
    While !(cAliasSQL)-->(Eof())

    If (!Empty((cAliasSQL)->TR_OK) .AND. (cAliasSQL)->TR_ST==' ')     //Se diferente de vazio, é porque foi marcado
        
        RecLock( cAliasSQL, .F. )
        (cAliasSQL)->D2_XMARKFP := '  '
         MsUnlock()

        //cStatus   := TRB->TR_ST            
        cNota     := cAliasSQL->VV0_NUMNFI
        cSerie    := cAliasSQL->VV0_SERNFI
        cCHASSI   := cAliasSQL->VRK_CHASSI
        cDescri   := cAliasSQL->VX5_DESCRI
        dEmis     := cAliasSQL->VV0_DATEMI
        cPedido   := cAliasSQL->D2_PEDIDO
        //cTpVenda  := cAliasSQL->TR_TPVENDA
        cNome     := cAliasSQL->A1_NOME   //Recusado por: " + _cCodUs + " - " + _cNomeUs + " Data: " + DTOC(Date()) + " Hora: " + Time()
        cNomeRed  := cAliasSQL->A1_NREDUZ
        nCNPJ     := cAliasSQL->A1_CGC
        ND2RECO   := cAliasSQL->TR_RECO
      
        IF lOk  .AND. !Empty(cEmail) 
            Grv_email(cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ)
            lMail := .T.
        EndIf
    ENDIF

    TRB->( dbSkip() )

EndDo

//Envia e-mail
If lMail

    //Chamada para gerar o relatório com os dados escolhidos = TRB
    ZFATR028A()   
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
        U_ZGENMAIL(	cMail ,	, cCadastro, cHtml , aAttach , , , , _cRot, , )   //Parâmetro 05 = Anexos

        //SD2->( DbGoTo( ND2RECO ) )
        //RecLock( "SD2", .F. )
        //    SD2->D2_XDTEMA := DDataBase  
        //MsUnlock()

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
    ENDIF

Endif

//Popular_Temporaria()
oBrowse:Refresh(.T.) 
oTempTable:Delete()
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
Static Function Grv_email(cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ)

    AADD(_aObsQ,{cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ})

    If File(__cArqTxt) //--Verifica existencia do arquivo
        AADD(aAttach, __cArqTxt)
    EndIf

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

    aadd(aEnvMail,{cEMail , cCadastro , cCadastro , cHtml , cSerie , dEmis , cPedido , cTpVenda , cNome, cNomeRed , nCNPJ , Alltrim(cCHASSI)})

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

    cArquivo := cGetFile(cExtens,cTitulo,,cMainPath,.F.)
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

 	TRB->(dbGoTop())
	If TRB->(!Eof())
	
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
		
		While TRB->(!EoF())

			oFWMSExcel:AddRow( cAba1	,cTabela1,{ TR_PEDIDO,;    //--Num. Pedido
													TR_DESCRI,;    //--Rede
													TR_CHASSI,;    //--Chassi
													TR_OPCION,;    //--Opcional	
													TR_DESCOPC,;   //--Descr. Opcional	
													TR_COREXT,;    //--Descr. Cor Externa
													TR_MODVEI,;    //--Modelo           
													TR_FABMOD,;    //--Ano Fabr/Mod
													TR_NOTA,;      //--Numero NF             
													TR_SERIE,;     //--Serie NF                
													TR_EMISSAO,;   //--Dt Emiss„o Pedido
													TR_VALTAB,;    //--Vlr Tabela
													TR_VALFAT,;    //--Vlr Faturado
													TR_CHVNFE,;    //--Chave NF
													TR_EMISSAO,;   //--Dt Emiss„o Nota Fiscal
													TR_FORPAG,;
													TR_DESCCP,;
													TR_XFORPAG,;
													TR_DESCTES,;                                                        
													TR_EMISTIT,;    //--Dt Emiss„o Tit.
													TR_VENCTIT,;    //--Dt Vencimento Tit.
													TR_BAIXATT,;    //--Dt Baixa Financeira  
													TR_VALTIT,;     //--Valor Tit.
													TR_VALPAR,;     //--Parcela
													TR_SALDO,;      //--Saldo
													TR_CNPJ,;       //--CPF/CNPJ
													TR_NOME,;       //--Nome
													TR_MUNIC,;      //--Municipio
													TR_ESTADO,;     //--Estado
													TR_NFORI,;      //--DevoluÁ„o
													TR_DEVDOC,;     //--NF Devolucao
													TR_DEVSER,;     //--Serie NF Devolucao
													TR_EMISDV,;     //--Dt NF Devolucao
													TR_CODMAR,;     //--CÛd. Marca
													TR_NREDUZ })    //--Nome Fantasia
			TRB->(DbSkip())
		END

		// Ativando o arquivo e gerando o xml.
		oFWMsExcel:Activate()
		oFWMsExcel:GetXMLFile(cArquivo)

		oFWMsExcel:DeActivate()
		FreeObj(oFWMsExcel)

		// Abrindo o excel e abrindo o arquivo xml.
		oExcel := MsExcel():New()           // Abre uma nova conex„o com Excel.
		oExcel:WorkBooks:Open(cArquivo)     // Abre uma planilha.
		oExcel:SetVisible(.T.)              // Visualiza a planilha.
		oExcel:Destroy()                    // Encerra o processo do gerenciador de tarefas.

	Else
		ApMsgAlert( "Não foi encontrado nenhuma nota fiscal com os parametros informados!!" )
	EndIf

	TRB->(DbCloseArea())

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
