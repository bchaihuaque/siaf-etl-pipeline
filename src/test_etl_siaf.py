# test_etl_siaf.py
import pytest
import tempfile
import os

@pytest.fixture
def mock_csv_semicolon(tmp_path):
    """Crea un CSV temporal con separador punto y coma"""
    file = tmp_path / "test_semicolon.csv"
    content = """ANO_EJE;MES_EJE;MONTO_DEVENGADO
2024;01;1500.50
2024;02;2300.75"""
    file.write_text(content, encoding='latin-1')
    return str(file)

@pytest.fixture
def mock_csv_comma(tmp_path):
    """Crea un CSV temporal con separador coma"""
    file = tmp_path / "test_comma.csv"
    content = """ANO_EJE,MES_EJE,MONTO_DEVENGADO
2024,01,1500.50
2024,02,2300.75"""
    file.write_text(content, encoding='latin-1')
    return str(file)

def test_detect_separator_semicolon(mock_csv_semicolon):
    from etl_siaf_mejorado import detect_separator
    assert detect_separator(mock_csv_semicolon) == ';'

def test_detect_separator_comma(mock_csv_comma):
    from etl_siaf_mejorado import detect_separator
    assert detect_separator(mock_csv_comma) == ','

